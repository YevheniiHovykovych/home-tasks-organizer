/// Стадія завантаження даних. Спільна для всіх станів BLoC і Cubit.
enum LoadStatus { initial, loading, ready, failure }
