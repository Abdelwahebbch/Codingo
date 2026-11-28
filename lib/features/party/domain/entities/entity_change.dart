enum ChangeType { create, update, delete, unknown }

/// A realtime change to an entity.
class EntityChange<T> {
  const EntityChange(this.type, this.entity);

  final ChangeType type;
  final T entity;
}
