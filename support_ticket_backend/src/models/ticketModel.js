
const TICKET_CATEGORIES = [
  'IT Support',
  'Software Bug',
  'Hardware',
  'Access Request',
  'General',
];

const TICKET_PRIORITIES = [
  'Low',
  'Medium',
  'High',
  'Critical',
];

const TICKET_STATUSES = [
  'Open',
  'In Progress',
  'Pending Info',
  'Resolved',
  'Closed',
  'Reopened',
];

const createTicketData = ({
  title,
  description,
  category,
  priority,
  createdBy,
}) => {
  return {
    title: title.trim(),
    description: description.trim(),
    category,
    priority,
    status: 'Open',
    createdBy,
    assignedTo: null,
    attachmentUrl: null,
    createdAt: new Date(),
    updatedAt: new Date(),
  };
};

module.exports = {
  TICKET_CATEGORIES,
  TICKET_PRIORITIES,
  TICKET_STATUSES,
  createTicketData,
};
