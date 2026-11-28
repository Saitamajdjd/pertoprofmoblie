enum UserRole {
  student('aluno'),
  teacher('professor');

  const UserRole(this.label);

  final String label;
}
