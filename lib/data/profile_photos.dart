/// Готові HTTPS-посилання на аватари для вибору фото профілю.
///
/// Використано відкритий сервіс DiceBear (формат PNG, версія API 10.x).
/// Якщо сервіс стане недоступним, віджет `UserAvatar` покаже піктограму
/// замість зображення, а список можна замінити на будь-які HTTPS-посилання.
const List<String> presetProfilePhotos = [
  'https://api.dicebear.com/10.x/lorelei/png?seed=Kitchen',
  'https://api.dicebear.com/10.x/lorelei/png?seed=Garden',
  'https://api.dicebear.com/10.x/lorelei/png?seed=Laundry',
  'https://api.dicebear.com/10.x/lorelei/png?seed=Sunrise',
  'https://api.dicebear.com/10.x/lorelei/png?seed=Orchard',
  'https://api.dicebear.com/10.x/lorelei/png?seed=Harbor',
];
