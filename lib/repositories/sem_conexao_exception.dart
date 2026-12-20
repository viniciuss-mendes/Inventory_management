/// Thrown when there is no connection and nothing was saved on this device, so
/// the data may exist without the app knowing.
class SemConexaoException implements Exception {
  const SemConexaoException();
}
