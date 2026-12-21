
const { db } = require('../config/firebase');

const {
  TICKET_CATEGORIES,
  TICKET_PRIORITIES,
  createTicketData,
} = require('../models/ticketModel');

const uploadToCloudinary = require('../utils/cloudinaryUpload');
const cloudinary = require('../config/cloudinary');

// Create a new support ticket with automatic agent assignment and image uploads
const createTicket = async (req, res) => {
  const uploadedImages = [];

  try {
    const { title, description, category, priority } = req.body;

    // Validate required fields
    if (!title || !description || !category || !priority) {
      return res.status(400).json({
        success: false,
        message: 'All fields are required',
      });
    }

    // Validate title
    if (
      typeof title !== 'string' ||
      title.trim().length < 3 ||
      title.trim().length > 100
    ) {
      return res.status(400).json({
        success: false,
        message: 'Title must contain 3 to 100 characters',
      });
    }

    // Validate description
    if (
      typeof description !== 'string' ||
      description.trim().length < 10 ||
      description.trim().length > 2000
    ) {
      return res.status(400).json({
        success: false,
        message: 'Description must contain 10 to 2000 characters',
      });
    }

    // Validate category
    if (!TICKET_CATEGORIES.includes(category)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid ticket category',
      });
    }

    // Validate priority
    if (!TICKET_PRIORITIES.includes(priority)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid ticket priority',
      });
    }

    // Get uploaded files
    const files = req.files || [];

    if (files.length > 5) {
      return res.status(400).json({
        success: false,
        message: 'Maximum 5 images are allowed',
      });
    }

    // Upload images to Cloudinary before Firestore transaction
    for (const file of files) {
      const image = await uploadToCloudinary(
        file.buffer,
        'support-tickets'
      );

      uploadedImages.push(image);
    }

    const createdBy = req.user.uid;
    const counterRef = db.collection('counters').doc('ticketCounter');

    // Create ticket and automatically assign an agent
    const ticket = await db.runTransaction(async (transaction) => {
      const counterSnapshot = await transaction.get(counterRef);

      const currentNumber = counterSnapshot.exists
        ? counterSnapshot.data().currentNumber
        : 1000;

      const nextNumber = currentNumber + 1;
      const ticketId = `TKT-${nextNumber}`;

      // Find all support agents
      const agentsQuery = db
        .collection('users')
        .where('role', '==', 'support_agent');

      const agentsSnapshot = await transaction.get(agentsQuery);

      // Filter eligible active agents
      const eligibleAgents = agentsSnapshot.docs
        .map((doc) => ({
          uid: doc.id,
          ...doc.data(),
        }))
        .filter(
          (agent) =>
            agent.isActive === true &&
            Array.isArray(agent.assignedCategories) &&
            agent.assignedCategories.includes(category)
        );

      let selectedAgentId = null;
      let lowestWorkload = Infinity;

      // Find agent with the lowest active workload
      for (const agent of eligibleAgents) {
        const workloadQuery = db
          .collection('tickets')
          .where('assignedTo', '==', agent.uid)
          .where('status', 'in', [
            'Open',
            'In Progress',
            'Pending Info',
            'Reopened',
          ]);

        const workloadSnapshot = await transaction.get(workloadQuery);
        const workload = workloadSnapshot.size;

        if (workload < lowestWorkload) {
          lowestWorkload = workload;
          selectedAgentId = agent.uid;
        }
      }

      const ticketRef = db.collection('tickets').doc(ticketId);

      const ticketData = createTicketData({
        title: title.trim(),
        description: description.trim(),
        category,
        priority,
        createdBy,
      });

      ticketData.assignedTo = selectedAgentId;

      // Save Cloudinary image metadata in Firestore
      ticketData.images = uploadedImages;

      transaction.set(counterRef, {
        currentNumber: nextNumber,
      });

      transaction.create(ticketRef, {
        ticketId,
        ...ticketData,
      });

      return {
        ticketId,
        ...ticketData,
      };
    });

    return res.status(201).json({
      success: true,
      message: ticket.assignedTo
        ? 'Ticket created and assigned successfully'
        : 'Ticket created successfully. No eligible support agent is currently available.',
      ticket,
    });

  } catch (error) {
    console.error('Create ticket error:', error);

    // Delete uploaded Cloudinary images if ticket creation fails
    for (const image of uploadedImages) {
      try {
        await cloudinary.uploader.destroy(image.publicId);
      } catch (cleanupError) {
        console.error(
          'Cloudinary cleanup failed:',
          image.publicId,
          cleanupError
        );
      }
    }

    return res.status(500).json({
      success: false,
      message: 'Failed to create ticket',
    });
  }
};


// Get tickets created by the logged-in user
const getMyTickets = async (req, res) => {
  try {
    const snapshot = await db
      .collection('tickets')
      .where('createdBy', '==', req.user.uid)
      .get();

    const tickets = await Promise.all(
      snapshot.docs.map(async (doc) => {
        const ticket = doc.data();

        let assignmentStatus = 'Unassigned';
        let assignedAgentName = null;

        if (
          ticket.assignedTo &&
          ticket.assignedTo.toString().trim() !== ''
        ) {
          const agentSnapshot = await db
            .collection('users')
            .doc(ticket.assignedTo)
            .get();

          if (agentSnapshot.exists) {
            const agent = agentSnapshot.data();

            if (
              agent.role === 'support_agent' &&
              agent.isActive === true
            ) {
              assignmentStatus = 'Assigned';
              assignedAgentName = agent.name || 'Support Agent';
            } else {
              assignmentStatus = 'Agent Inactive';
            }
          } else {
            assignmentStatus = 'Agent Unavailable';
          }
        }

        return {
          ...ticket,
          assignmentStatus,
          assignedAgentName,
        };
      })
    );

    tickets.sort((a, b) => {
      const aTime = a.createdAt?.toMillis?.() ?? 0;
      const bTime = b.createdAt?.toMillis?.() ?? 0;

      return bTime - aTime;
    });

    return res.status(200).json({
      success: true,
      count: tickets.length,
      tickets,
    });
  } catch (error) {
    console.error('Get tickets error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve tickets',
    });
  }
};


// Add a comment to a ticket
const addComment = async (req, res) => {
  try {
    const { id } = req.params;
    const { message, visibility } = req.body;
    const userId = req.user.uid;

    // Validate message
    if (
      !message ||
      typeof message !== 'string' ||
      message.trim().length < 1 ||
      message.trim().length > 1000
    ) {
      return res.status(400).json({
        success: false,
        message: 'Comment must contain 1 to 1000 characters',
      });
    }

    // Validate visibility
    if (!['public', 'internal'].includes(visibility)) {
      return res.status(400).json({
        success: false,
        message: 'Visibility must be public or internal',
      });
    }

    // Fetch user profile
    const userSnapshot = await db
      .collection('users')
      .doc(userId)
      .get();

    if (!userSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'User profile not found',
      });
    }

    const user = userSnapshot.data();

    // Fetch ticket
    const ticketRef = db.collection('tickets').doc(id);
    const ticketSnapshot = await ticketRef.get();

    if (!ticketSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'Ticket not found',
      });
    }

    const ticket = ticketSnapshot.data();

    // Authorization rules
    if (user.role === 'end_user') {
      if (ticket.createdBy !== userId) {
        return res.status(403).json({
          success: false,
          message: 'You cannot comment on this ticket',
        });
      }

      if (visibility !== 'public') {
        return res.status(403).json({
          success: false,
          message: 'End users cannot add internal notes',
        });
      }
    } else if (user.role === 'support_agent') {
      if (user.isActive !== true) {
        return res.status(403).json({
          success: false,
          message: 'Inactive agents cannot comment',
        });
      }

      if (ticket.assignedTo !== userId) {
        return res.status(403).json({
          success: false,
          message: 'You are not assigned to this ticket',
        });
      }
    } else if (user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'You are not authorized to comment',
      });
    }

    // Save comment
    const commentData = {
      userId,
      userName: user.name || 'Unknown',
      userRole: user.role,
      message: message.trim(),
      visibility,
      createdAt: new Date(),
    };

    const commentRef = await ticketRef
      .collection('comments')
      .add(commentData);

    return res.status(201).json({
      success: true,
      message: 'Comment added successfully',
      comment: {
        commentId: commentRef.id,
        ...commentData,
      },
    });
  } catch (error) {
    console.error('Add comment error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to add comment',
    });
  }
};


// Get comments for a ticket
const getComments = async (req, res) => {
  try {
    const { id } = req.params;
    const userId = req.user.uid;

    // Fetch user profile
    const userSnapshot = await db
      .collection('users')
      .doc(userId)
      .get();

    if (!userSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'User profile not found',
      });
    }

    const user = userSnapshot.data();

    // Fetch ticket
    const ticketRef = db.collection('tickets').doc(id);
    const ticketSnapshot = await ticketRef.get();

    if (!ticketSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'Ticket not found',
      });
    }

    const ticket = ticketSnapshot.data();

    // Check ticket access
    if (user.role === 'end_user') {
      if (ticket.createdBy !== userId) {
        return res.status(403).json({
          success: false,
          message: 'You cannot view comments on this ticket',
        });
      }
    } else if (user.role === 'support_agent') {
      if (user.isActive !== true) {
        return res.status(403).json({
          success: false,
          message: 'Inactive agents cannot view ticket comments',
        });
      }

      if (ticket.assignedTo !== userId) {
        return res.status(403).json({
          success: false,
          message: 'You are not assigned to this ticket',
        });
      }
    } else if (user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'You are not authorized to view these comments',
      });
    }

    // Retrieve comments
    const snapshot = await ticketRef
      .collection('comments')
      .orderBy('createdAt', 'asc')
      .get();

    let comments = snapshot.docs.map((doc) => ({
      commentId: doc.id,
      ...doc.data(),
    }));

    // End users can only see public comments
    if (user.role === 'end_user') {
      comments = comments.filter(
        (comment) => comment.visibility === 'public'
      );
    }

    return res.status(200).json({
      success: true,
      count: comments.length,
      comments,
    });
  } catch (error) {
    console.error('Get comments error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve comments',
    });
  }
};


// Get tickets assigned to the logged-in support agent
const getAssignedTickets = async (req, res) => {
  try {
    // Fetch agent profile
    const agentSnapshot = await db
      .collection('users')
      .doc(req.user.uid)
      .get();

    if (!agentSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'Agent profile not found',
      });
    }

    const agent = agentSnapshot.data();

    // Verify role
    if (agent.role !== 'support_agent') {
      return res.status(403).json({
        success: false,
        message: 'Only support agents can access assigned tickets',
      });
    }

    // Verify active status
    if (agent.isActive !== true) {
      return res.status(403).json({
        success: false,
        message: 'Your account is inactive. You cannot access assigned tickets.',
      });
    }

    // Fetch assigned tickets only after authorization
    const snapshot = await db
      .collection('tickets')
      .where('assignedTo', '==', req.user.uid)
      .get();

    const tickets = snapshot.docs.map((doc) => doc.data());

    tickets.sort(
      (a, b) =>
        (b.createdAt?.toMillis?.() ?? 0) -
        (a.createdAt?.toMillis?.() ?? 0)
    );

    return res.status(200).json({
      success: true,
      count: tickets.length,
      tickets,
    });
  } catch (error) {
    console.error('Get assigned tickets error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve assigned tickets',
    });
  }
};


// Update ticket status
const updateTicketStatus = async (req, res) => {
  try {
    const { id } = req.params;
    const { status, reason } = req.body;
    const userId = req.user.uid;

    // Fetch user profile
    const userSnapshot = await db
      .collection('users')
      .doc(userId)
      .get();

    if (!userSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'User profile not found',
      });
    }

    const user = userSnapshot.data();

    const ticketRef = db.collection('tickets').doc(id);

    const validStatuses = [
      'Open',
      'In Progress',
      'Pending Info',
      'Resolved',
      'Closed',
      'Reopened',
    ];

    if (!validStatuses.includes(status)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid ticket status',
      });
    }

    // End-user reopening requires a reason
    if (
      user.role === 'end_user' &&
      status === 'Reopened' &&
      (!reason ||
        typeof reason !== 'string' ||
        reason.trim().length < 5 ||
        reason.trim().length > 500)
    ) {
      return res.status(400).json({
        success: false,
        message: 'Reopening reason must contain 5 to 500 characters',
      });
    }

    const result = await db.runTransaction(async (transaction) => {
      const ticketSnapshot = await transaction.get(ticketRef);

      if (!ticketSnapshot.exists) {
        throw new Error('TICKET_NOT_FOUND');
      }

      const ticket = ticketSnapshot.data();
      const currentStatus = ticket.status;

      let allowed = false;

      // Support Agent permissions
      if (user.role === 'support_agent') {
        if (user.isActive !== true) {
          throw new Error('INACTIVE_AGENT');
        }

        if (ticket.assignedTo !== userId) {
          throw new Error('NOT_ASSIGNED_AGENT');
        }

        const agentTransitions = {
          Open: ['In Progress'],
          'In Progress': ['Pending Info', 'Resolved'],
          'Pending Info': ['In Progress', 'Resolved'],
          Reopened: ['In Progress'],
        };

        allowed =
          agentTransitions[currentStatus]?.includes(status) ?? false;
      }

      // End User permissions
      else if (user.role === 'end_user') {
        if (ticket.createdBy !== userId) {
          throw new Error('NOT_TICKET_OWNER');
        }

        allowed =
          currentStatus === 'Resolved' &&
          ['Closed', 'Reopened'].includes(status);
      } else {
        throw new Error('UNAUTHORIZED_ROLE');
      }

      if (!allowed) {
        throw new Error('INVALID_TRANSITION');
      }

      const auditRef = ticketRef.collection('audit').doc();

      const auditData = {
        action: 'STATUS_CHANGED',
        previousStatus: currentStatus,
        newStatus: status,
        changedBy: userId,
        changedByRole: user.role,
        createdAt: new Date(),
      };

      if (user.role === 'end_user' && status === 'Reopened') {
        auditData.reason = reason.trim();
      }

      transaction.update(ticketRef, {
        status,
        updatedAt: new Date(),
      });

      transaction.set(auditRef, auditData);

      return {
        ticketId: id,
        previousStatus: currentStatus,
        newStatus: status,
      };
    });

    return res.status(200).json({
      success: true,
      message: 'Ticket status updated successfully',
      ticket: result,
    });
  } catch (error) {
    console.error('Update ticket status error:', error);

    const errors = {
      TICKET_NOT_FOUND: [404, 'Ticket not found'],
      NOT_ASSIGNED_AGENT: [403, 'You are not assigned to this ticket'],
      NOT_TICKET_OWNER: [403, 'You cannot update another user ticket'],
      INACTIVE_AGENT: [403, 'Inactive agents cannot update tickets'],
      INVALID_TRANSITION: [400, 'This status transition is not allowed'],
      UNAUTHORIZED_ROLE: [403, 'You are not authorized to update this ticket'],
    };

    if (errors[error.message]) {
      const [statusCode, message] = errors[error.message];

      return res.status(statusCode).json({
        success: false,
        message,
      });
    }

    return res.status(500).json({
      success: false,
      message: 'Failed to update ticket status',
    });
  }
};


module.exports = {
  createTicket,
  getMyTickets,
  addComment,
  getComments,
  getAssignedTickets,
  updateTicketStatus,
};
