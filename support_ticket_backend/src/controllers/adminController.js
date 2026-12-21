
const { db, auth } = require('../config/firebase');

const {
  TICKET_CATEGORIES,
  TICKET_PRIORITIES,
  TICKET_STATUSES,
} = require('../models/ticketModel');

const ACTIVE_TICKET_STATUSES = [
  'Open',
  'In Progress',
  'Pending Info',
  'Reopened',
];

// Automatically assign existing unassigned tickets to eligible agents.
const assignUnassignedTickets = async () => {
  const agentsSnapshot = await db
    .collection('users')
    .where('role', '==', 'support_agent')
    .get();

  const agents = agentsSnapshot.docs
    .map((doc) => ({
      uid: doc.id,
      ...doc.data(),
    }))
    .filter(
      (agent) =>
        agent.isActive === true &&
        Array.isArray(agent.assignedCategories)
    );

  if (agents.length === 0) {
    return 0;
  }

  const ticketsSnapshot = await db
    .collection('tickets')
    .get();

  const tickets = ticketsSnapshot.docs.map((doc) => ({
    id: doc.id,
    ...doc.data(),
  }));

  // Calculate current active workload for every active agent.
  const workloads = {};

  agents.forEach((agent) => {
    workloads[agent.uid] = tickets.filter(
      (ticket) =>
        ticket.assignedTo === agent.uid &&
        ACTIVE_TICKET_STATUSES.includes(ticket.status)
    ).length;
  });

  // Find tickets that are unassigned and still active.
  const unassignedTickets = tickets
    .filter(
      (ticket) =>
        (ticket.assignedTo == null || ticket.assignedTo === '') &&
        ACTIVE_TICKET_STATUSES.includes(ticket.status)
    )
    .sort((a, b) => {
      const aTime = a.createdAt?.toMillis?.() ?? 0;
      const bTime = b.createdAt?.toMillis?.() ?? 0;
      return aTime - bTime;
    });

  let assignedCount = 0;

  for (const ticket of unassignedTickets) {
    // Find active agents who support this ticket category.
    const eligibleAgents = agents
      .filter(
        (agent) =>
          agent.assignedCategories.includes(ticket.category)
      )
      .sort(
        (a, b) =>
          workloads[a.uid] - workloads[b.uid]
      );

    if (eligibleAgents.length === 0) {
      continue;
    }

    const selectedAgent = eligibleAgents[0];

    const ticketRef = db.collection('tickets').doc(ticket.id);
    const agentRef = db.collection('users').doc(selectedAgent.uid);

    try {
      const wasAssigned = await db.runTransaction(
        async (transaction) => {
          const [ticketDoc, agentDoc] = await Promise.all([
            transaction.get(ticketRef),
            transaction.get(agentRef),
          ]);

          if (!ticketDoc.exists || !agentDoc.exists) {
            return false;
          }

          const currentTicket = ticketDoc.data();
          const currentAgent = agentDoc.data();

          // Never overwrite an existing assignment.
          if (
            currentTicket.assignedTo != null &&
            currentTicket.assignedTo !== ''
          ) {
            return false;
          }

          // Recheck agent eligibility before assignment.
          if (
            currentAgent.role !== 'support_agent' ||
            currentAgent.isActive !== true ||
            !Array.isArray(currentAgent.assignedCategories) ||
            !currentAgent.assignedCategories.includes(
              currentTicket.category
            )
          ) {
            return false;
          }

          if (
            !ACTIVE_TICKET_STATUSES.includes(
              currentTicket.status
            )
          ) {
            return false;
          }

          transaction.update(ticketRef, {
            assignedTo: selectedAgent.uid,
            updatedAt: new Date(),
          });

          return true;
        }
      );

      if (wasAssigned) {
        assignedCount++;
        workloads[selectedAgent.uid]++;
      }
    } catch (error) {
      console.error(
        `Failed to assign ticket ${ticket.id}:`,
        error
      );
    }
  }

  return assignedCount;
};


// Create a new support agent
const createSupportAgent = async (req, res) => {
  try {
    const { name, email, password, categories } = req.body;

    if (!name || !email || !password || !categories) {
      return res.status(400).json({
        success: false,
        message: 'Name, email, password and categories are required',
      });
    }

    if (typeof name !== 'string' || name.trim().length < 2) {
      return res.status(400).json({
        success: false,
        message: 'Name must contain at least 2 characters',
      });
    }

    if (
      typeof email !== 'string' ||
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())
    ) {
      return res.status(400).json({
        success: false,
        message: 'Invalid email address',
      });
    }

    if (typeof password !== 'string' || password.length < 8) {
      return res.status(400).json({
        success: false,
        message: 'Password must contain at least 8 characters',
      });
    }

    if (!Array.isArray(categories) || categories.length === 0) {
      return res.status(400).json({
        success: false,
        message: 'Select at least one category',
      });
    }

    const invalidCategories = categories.filter(
      (category) => !TICKET_CATEGORIES.includes(category)
    );

    if (invalidCategories.length > 0) {
      return res.status(400).json({
        success: false,
        message: 'Invalid ticket categories',
        invalidCategories,
      });
    }

    const uniqueCategories = [...new Set(categories)];

    const userRecord = await auth.createUser({
      email: email.trim().toLowerCase(),
      password,
      displayName: name.trim(),
    });

    const agentProfile = {
      uid: userRecord.uid,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      role: 'support_agent',
      assignedCategories: uniqueCategories,
      isActive: true,
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    try {
      await db
        .collection('users')
        .doc(userRecord.uid)
        .create(agentProfile);
    } catch (firestoreError) {
      await auth.deleteUser(userRecord.uid);
      throw firestoreError;
    }

    // Assign matching previously unassigned tickets.
    let assignedTicketCount = 0;

    try {
      assignedTicketCount = await assignUnassignedTickets();
    } catch (assignmentError) {
      console.error(
        'Automatic ticket assignment error:',
        assignmentError
      );
    }

    return res.status(201).json({
      success: true,
      message: 'Support agent created successfully',
      agent: agentProfile,
      assignedTicketCount,
    });

  } catch (error) {
    console.error('Create support agent error:', error);

    if (error.code === 'auth/email-already-exists') {
      return res.status(409).json({
        success: false,
        message: 'An account with this email already exists',
      });
    }

    return res.status(500).json({
      success: false,
      message: 'Failed to create support agent',
    });
  }
};


// Deactivate a support agent
const deleteSupportAgent = async (req, res) => {
  try {
    const { agentId } = req.params;

    if (!agentId) {
      return res.status(400).json({
        success: false,
        message: 'Agent ID is required',
      });
    }

    const agentRef = db.collection('users').doc(agentId);
    const agentSnapshot = await agentRef.get();

    if (!agentSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'Agent not found',
      });
    }

    const agent = agentSnapshot.data();

    if (agent.role !== 'support_agent') {
      return res.status(400).json({
        success: false,
        message: 'Selected user is not a support agent',
      });
    }

    await auth.updateUser(agentId, {
      disabled: true,
    });

    await agentRef.update({
      isActive: false,
      updatedAt: new Date(),
    });

    return res.status(200).json({
      success: true,
      message: 'Support agent deactivated successfully',
      agentId,
    });

  } catch (error) {
    console.error('Delete support agent error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to deactivate support agent',
    });
  }
};


// Get all support agents
const getSupportAgents = async (req, res) => {
  try {
    const snapshot = await db
      .collection('users')
      .where('role', '==', 'support_agent')
      .get();

    const agents = snapshot.docs.map((doc) => {
      const agent = doc.data();

      return {
        uid: doc.id,
        name: agent.name,
        email: agent.email,
        assignedCategories: agent.assignedCategories || [],
        isActive: agent.isActive ?? true,
      };
    });

    return res.status(200).json({
      success: true,
      count: agents.length,
      agents,
    });

  } catch (error) {
    console.error('Get support agents error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to fetch support agents',
    });
  }
};


// Get Admin Dashboard Analytics
const getDashboardAnalytics = async (req, res) => {
  try {
    const ticketsSnapshot = await db
      .collection('tickets')
      .get();

    const tickets = ticketsSnapshot.docs.map((doc) => doc.data());

    const agentsSnapshot = await db
      .collection('users')
      .where('role', '==', 'support_agent')
      .get();

    const agents = agentsSnapshot.docs.map((doc) => ({
      uid: doc.id,
      ...doc.data(),
    }));

    const statusCounts = {};
    TICKET_STATUSES.forEach((status) => {
      statusCounts[status] = 0;
    });

    const priorityCounts = {};
    TICKET_PRIORITIES.forEach((priority) => {
      priorityCounts[priority] = 0;
    });

    const categoryCounts = {};
    TICKET_CATEGORIES.forEach((category) => {
      categoryCounts[category] = 0;
    });

    tickets.forEach((ticket) => {
      if (statusCounts[ticket.status] !== undefined) {
        statusCounts[ticket.status]++;
      }

      if (priorityCounts[ticket.priority] !== undefined) {
        priorityCounts[ticket.priority]++;
      }

      if (categoryCounts[ticket.category] !== undefined) {
        categoryCounts[ticket.category]++;
      }
    });

    const agentWorkload = agents.map((agent) => {
      const activeTicketCount = tickets.filter(
        (ticket) =>
          ticket.assignedTo === agent.uid &&
          ACTIVE_TICKET_STATUSES.includes(ticket.status)
      ).length;

      return {
        uid: agent.uid,
        name: agent.name || 'Unknown',
        email: agent.email || '',
        isActive: agent.isActive ?? true,
        activeTicketCount,
      };
    });

    return res.status(200).json({
      success: true,
      analytics: {
        totalTickets: tickets.length,
        statusCounts,
        priorityCounts,
        categoryCounts,
        agentWorkload,
      },
    });

  } catch (error) {
    console.error('Get dashboard analytics error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to fetch dashboard analytics',
    });
  }
};


// Get all registered End Users
const getAllUsers = async (req, res) => {
  try {
    const snapshot = await db
      .collection('users')
      .where('role', '==', 'end_user')
      .get();

    const users = snapshot.docs.map((doc) => {
      const user = doc.data();

      return {
        uid: doc.id,
        name: user.name || '',
        email: user.email || '',
        role: user.role,
        createdAt: user.createdAt || null,
      };
    });

    return res.status(200).json({
      success: true,
      count: users.length,
      users,
    });

  } catch (error) {
    console.error('Get all end users error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to fetch end users',
    });
  }
};


// Reactivate an inactive support agent
const activateSupportAgent = async (req, res) => {
  try {
    const { agentId } = req.params;

    if (!agentId) {
      return res.status(400).json({
        success: false,
        message: 'Agent ID is required',
      });
    }

    const agentRef = db.collection('users').doc(agentId);
    const agentDoc = await agentRef.get();

    if (!agentDoc.exists) {
      return res.status(404).json({
        success: false,
        message: 'Support agent not found',
      });
    }

    const agentData = agentDoc.data();

    if (agentData.role !== 'support_agent') {
      return res.status(400).json({
        success: false,
        message: 'This user is not a support agent',
      });
    }

    if (agentData.isActive === true) {
      return res.status(400).json({
        success: false,
        message: 'Agent is already active',
      });
    }

    await auth.updateUser(agentId, {
      disabled: false,
    });

    await agentRef.update({
      isActive: true,
      updatedAt: new Date(),
    });

    // Assign matching previously unassigned tickets.
    let assignedTicketCount = 0;

    try {
      assignedTicketCount = await assignUnassignedTickets();
    } catch (assignmentError) {
      console.error(
        'Automatic ticket assignment error:',
        assignmentError
      );
    }

    return res.status(200).json({
      success: true,
      message: 'Support agent reactivated successfully',
      assignedTicketCount,
    });

  } catch (error) {
    console.error('Activate support agent error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to reactivate support agent',
    });
  }
};


const getEndUserDetails = async (req, res) => {
  try {
    const { userId } = req.params;

    if (!userId) {
      return res.status(400).json({
        success: false,
        message: 'User ID is required',
      });
    }

    // Fetch user profile.
    const userSnapshot = await db
      .collection('users')
      .doc(userId)
      .get();

    if (!userSnapshot.exists) {
      return res.status(404).json({
        success: false,
        message: 'User not found',
      });
    }

    const userData = userSnapshot.data();

    if (userData.role !== 'end_user') {
      return res.status(400).json({
        success: false,
        message: 'Selected account is not an end user',
      });
    }

    // Fetch tickets created by this user.
    const ticketsSnapshot = await db
      .collection('tickets')
      .where('createdBy', '==', userId)
      .get();

    const tickets = ticketsSnapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data(),
    }));

    // Sort newest tickets first.
    tickets.sort((a, b) => {
      const getTime = (date) => {
        if (!date) return 0;
        if (typeof date.toMillis === 'function') {
          return date.toMillis();
        }
        if (date instanceof Date) {
          return date.getTime();
        }
        return 0;
      };

      return getTime(b.createdAt) - getTime(a.createdAt);
    });

    const activeStatuses = [
      'Open',
      'In Progress',
      'Pending Info',
      'Reopened',
    ];

    const statistics = {
      totalTickets: tickets.length,

      activeTickets: tickets.filter(
        (ticket) => activeStatuses.includes(ticket.status)
      ).length,

      resolvedTickets: tickets.filter(
        (ticket) => ticket.status === 'Resolved'
      ).length,

      closedTickets: tickets.filter(
        (ticket) => ticket.status === 'Closed'
      ).length,
    };

    return res.status(200).json({
      success: true,

      user: {
        uid: userSnapshot.id,
        name: userData.name || '',
        email: userData.email || '',
        role: userData.role,
        createdAt: userData.createdAt || null,
      },

      statistics,
      tickets,
    });

  } catch (error) {
    console.error('Get end user details error:', error);

    return res.status(500).json({
      success: false,
      message: 'Failed to fetch end user details',
    });
  }
};



module.exports = {
  createSupportAgent,
  deleteSupportAgent,
  getSupportAgents,
  getDashboardAnalytics,
  getAllUsers,
  getEndUserDetails,
  activateSupportAgent,
};
