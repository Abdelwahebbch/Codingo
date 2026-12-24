/*
 * Every limit of the training centres, in one place. A line such as
 * CLASS_MAX_ACTIVE=20 in functions/.env replaces a value at the next deployment.
 */
const limit = (name, value) => {
  const given = Number(process.env[name]);
  return Number.isInteger(given) && given > 0 ? given : value;
};

/** Classes a teacher can have at the same time, without the archived ones. */
export const MAX_ACTIVE_CLASSES = limit('CLASS_MAX_ACTIVE', 10);

/** Wrong class and invite codes a user can try per hour. */
export const MAX_WRONG_CODES = limit('CLASS_MAX_WRONG_CODES', 10);

export const INVITE_DAYS = limit('CENTRE_INVITE_DAYS', 7);

/** Days before a class without any teacher left is deleted. */
export const ORPHAN_CLASS_DAYS = limit('CLASS_ORPHAN_DAYS', 30);
