// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get translate => 'Перевести';

  @override
  String get summarize => 'Кратко изложить';

  @override
  String get explain => 'Объяснить';

  @override
  String get refine => 'Улучшить';

  @override
  String get reply => 'Ответить';

  @override
  String get history => 'История';

  @override
  String get glossary => 'Словарь';

  @override
  String get settings => 'Настройки';

  @override
  String get suggestions => 'Подсказки';

  @override
  String get scamHighTitle =>
      'Предупреждение: это сообщение похоже на мошенничество';

  @override
  String get scamLowTitle =>
      'Осторожно: это сообщение может быть мошенничеством';

  @override
  String get scamGenericHint =>
      'Будьте осторожны, прежде чем отвечать, переходить по ссылкам или отправлять деньги.';

  @override
  String get copy => 'Копировать';

  @override
  String get save => 'Сохранить';

  @override
  String get copied => 'Скопировано';

  @override
  String get delete => 'Удалить';

  @override
  String get cancel => 'Отмена';

  @override
  String get ok => 'OK';

  @override
  String get confirm => 'Подтвердить';

  @override
  String get clear => 'Очистить';

  @override
  String get dismiss => 'Закрыть';

  @override
  String get required => 'Обязательно';

  @override
  String get addAction => 'Добавить';

  @override
  String get saveAction => 'Сохранить';

  @override
  String get next => 'Далее';

  @override
  String get skip => 'Пропустить';

  @override
  String get done => 'Готово';

  @override
  String get hintEnterText => 'Введите текст для перевода...';

  @override
  String detectedLang(String lang) {
    return 'Обнаружено: $lang';
  }

  @override
  String get autoDetect => 'Автоопределение';

  @override
  String get sourceLang => 'Исходный';

  @override
  String get targetLang => 'Целевой';

  @override
  String get swapLanguages => 'Поменять языки';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get sectionLanguage => 'Язык';

  @override
  String get sectionTranslation => 'Перевод';

  @override
  String get sectionAdvanced => 'Дополнительно';

  @override
  String get sectionOther => 'Другое';

  @override
  String get helpImproveApp => 'Помочь улучшить приложение';

  @override
  String get helpImproveAppHint =>
      'Делитесь анонимной информацией об использовании, чтобы улучшить TransKey. Тексты и фото не отправляются.';

  @override
  String get sectionSpeech => 'Озвучивание';

  @override
  String get targetLanguage => 'Целевой язык';

  @override
  String get sourceLanguage => 'Исходный язык';

  @override
  String get appLanguage => 'Язык приложения';

  @override
  String get saveHistory => 'Сохранять историю';

  @override
  String get romanization => 'Латинизация';

  @override
  String get replySuggestions => 'Подсказки для ответов';

  @override
  String get toneOverride => 'Тон перевода';

  @override
  String get replyToneOverride => 'Тон ответа';

  @override
  String get replyLanguage => 'Язык ответа';

  @override
  String get replyLanguageFromConversation => 'Из переписки';

  @override
  String get autoCloseResult => 'Автозакрытие результата';

  @override
  String get autoCloseSeconds => 'Автозакрытие (секунд)';

  @override
  String get autoCloseUnit => 'сек.';

  @override
  String get autoCloseDisabled => 'Выкл.';

  @override
  String get toneAuto => 'Авто';

  @override
  String get toneBusiness => 'Деловой';

  @override
  String get toneCasual => 'Непринуждённый';

  @override
  String get toneFormal => 'Формальный';

  @override
  String get tonePolite => 'Вежливый';

  @override
  String get toneTechnical => 'Технический';

  @override
  String get toneNeutral => 'Нейтральный';

  @override
  String get toneReplySameAsTranslate => 'Как при переводе';

  @override
  String get popupTo => 'Кому:';

  @override
  String get tabTranslate => 'Перевести';

  @override
  String get tabReply => 'Ответить';

  @override
  String get tabSummarize => 'Резюме';

  @override
  String get tabExplain => 'Объяснить';

  @override
  String get tabRefine => 'Улучшить';

  @override
  String get keyboardSetup => 'Настроить клавиатуру';

  @override
  String get keyboardSettingsTitle => 'Пузырь и клавиатура';

  @override
  String get keyboardSettingsSectionStatus => 'Кнопка TransKey';

  @override
  String get keyboardSettingsSectionBehavior => 'Как ведёт себя кнопка';

  @override
  String get imeSectionTitle => 'Клавиатура';

  @override
  String get imeKeyboardTitle => 'Клавиатура TransKey';

  @override
  String get imeStatusActive => 'Активна — ввод через TransKey';

  @override
  String get imeStatusEnabledNotSelected =>
      'Включена. Нажмите, чтобы переключиться на TransKey.';

  @override
  String get imeStatusNotEnabled =>
      'Не включена. Нажмите, чтобы включить в системных настройках.';

  @override
  String get bubbleSetup => 'Настроить кнопку TransKey';

  @override
  String get floatingBubble => 'Кнопка TransKey';

  @override
  String get bubbleActive => 'Активна';

  @override
  String get bubbleInactive => 'Неактивна';

  @override
  String get sendFeedback => 'Отправить отзыв';

  @override
  String get termsOfService => 'Условия использования';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get openSourceLicenses => 'Лицензии с открытым исходным кодом';

  @override
  String get version => 'Версия';

  @override
  String get upgrade => 'Обновить';

  @override
  String get upgradeToPro => 'Перейти на Pro';

  @override
  String get logOut => 'Выйти';

  @override
  String get changePassword => 'Сменить пароль';

  @override
  String get setPassword => 'Установить пароль';

  @override
  String get manageDevices => 'Управление устройствами';

  @override
  String get manageSubscription => 'Управление подпиской';

  @override
  String get currentPassword => 'Текущий пароль';

  @override
  String get newPassword => 'Новый пароль';

  @override
  String get confirmPassword => 'Подтвердите новый пароль';

  @override
  String get passwordTooShort => 'Пароль должен содержать минимум 8 символов';

  @override
  String get passwordMismatch => 'Пароли не совпадают';

  @override
  String get changePasswordSuccess => 'Пароль обновлён';

  @override
  String get changePasswordFailed => 'Не удалось обновить пароль';

  @override
  String get devicesTitle => 'Зарегистрированные устройства';

  @override
  String get devicesEmpty => 'Устройств пока нет.';

  @override
  String get devicesProLimit => 'Тариф Pro допускает до 2 устройств.';

  @override
  String get deviceCurrentThis => 'Это устройство';

  @override
  String deviceLastUsed(String date) {
    return 'Последнее использование: $date';
  }

  @override
  String get removeDevice => 'Удалить';

  @override
  String get removeDeviceConfirm =>
      'Удалить это устройство? Ему потребуется войти заново.';

  @override
  String get removeDeviceFailed => 'Не удалось удалить устройство';

  @override
  String get subscriptionTitle => 'Подписка';

  @override
  String get subscriptionStatus => 'Статус';

  @override
  String get subscriptionRenewsAt => 'Продлевается';

  @override
  String get subscriptionEndsAt => 'Заканчивается';

  @override
  String get subscriptionTrialEndsAt => 'Пробный период до';

  @override
  String get subscriptionInactive => 'Активная подписка отсутствует';

  @override
  String get subscriptionAdminGranted =>
      'Ваш тариф активирован службой поддержки, а не через самостоятельную оплату. Свяжитесь с нами для изменения или отмены.';

  @override
  String get subscriptionCancel => 'Отменить подписку';

  @override
  String get subscriptionCancelConfirm =>
      'Отменить подписку Pro? Pro останется до конца текущего периода.';

  @override
  String get subscriptionCancelled => 'Подписка закончится в день продления.';

  @override
  String get subscriptionCancelFailed => 'Не удалось отменить подписку';

  @override
  String get voicePickerTitle => 'Голос';

  @override
  String get voiceDefault => 'По умолчанию';

  @override
  String get speedPickerTitle => 'Скорость речи';

  @override
  String get speedNormal => 'Обычная';

  @override
  String get feedbackTitle => 'Отправить отзыв';

  @override
  String get feedbackHint => 'Расскажите, что вы думаете...';

  @override
  String get feedbackSend => 'Отправить';

  @override
  String get feedbackThanks => 'Спасибо за ваш отзыв!';

  @override
  String get feedbackFailed => 'Не удалось отправить отзыв';

  @override
  String get feedbackCatBug => 'Сообщить об ошибке';

  @override
  String get feedbackCatFeature => 'Запрос функции';

  @override
  String get feedbackCatOther => 'Другое';

  @override
  String get feedbackHintBug => 'Что вы ожидали и что произошло вместо этого?';

  @override
  String get feedbackHintFeature => 'Что бы вы хотели, чтобы TransKey умел?';

  @override
  String get feedbackHintOther => 'Поделитесь своими мыслями...';

  @override
  String get feedbackEmailLabel => 'Email (необязательно, для ответа)';

  @override
  String get selectLanguage => 'Выберите язык';

  @override
  String get searchLanguages => 'Поиск языков...';

  @override
  String get recent => 'Недавние';

  @override
  String get allLanguages => 'Все языки';

  @override
  String get login => 'Войти';

  @override
  String get signUp => 'Регистрация';

  @override
  String get logIn => 'Войти';

  @override
  String get createAccount => 'Создать аккаунт';

  @override
  String get guestBannerTitle => 'Вы вошли как гость';

  @override
  String get guestBannerSubtitle =>
      'Войдите, чтобы синхронизировать историю между устройствами и оформить подписку.';

  @override
  String get guestSubscribePrompt =>
      'Войдите или создайте аккаунт, чтобы оформить подписку.';

  @override
  String get continueWithGoogle => 'Продолжить с Google';

  @override
  String get orDivider => 'или';

  @override
  String get emailHint => 'Email';

  @override
  String get passwordHint => 'Пароль';

  @override
  String get nameHint => 'Ваше имя';

  @override
  String get nameRequired => 'Имя обязательно';

  @override
  String get emailRequired => 'Email обязателен';

  @override
  String get emailInvalid => 'Введите корректный email';

  @override
  String get passwordRequired => 'Пароль обязателен';

  @override
  String get passwordMinSix => 'Минимум 6 символов';

  @override
  String get forgotPassword => 'Забыли пароль?';

  @override
  String get forgotPasswordTitle => 'Сброс пароля';

  @override
  String get forgotPasswordSubtitle =>
      'Введите электронную почту вашего аккаунта, и мы пришлём ссылку для создания нового пароля.';

  @override
  String get forgotPasswordSend => 'Отправить ссылку';

  @override
  String get forgotPasswordSent =>
      'Если эта почта зарегистрирована, ссылка для сброса уже в пути. Проверьте входящие.';

  @override
  String get forgotPasswordError =>
      'Не удалось отправить письмо. Проверьте подключение и попробуйте снова.';

  @override
  String get proDeviceLimitError =>
      'Аккаунт Pro уже зарегистрирован на максимальном числе устройств';

  @override
  String get deviceLimitError => 'Слишком много аккаунтов на этом устройстве';

  @override
  String googleSignInFailed(String error) {
    return 'Ошибка входа через Google: $error';
  }

  @override
  String get googleNotConfigured =>
      'Вход через Google сейчас недоступен. Попробуйте другой способ входа.';

  @override
  String get googleSignInNoIdToken =>
      'Вход через Google не завершён. Попробуйте ещё раз.';

  @override
  String get proRequired => 'Требуется тариф Pro';

  @override
  String get noTextToTranslate => 'Сначала введите текст';

  @override
  String get errorGeneric => 'Что-то пошло не так';

  @override
  String get errorSessionExpired => 'Сессия истекла — войдите снова';

  @override
  String get errorInvalidCredentials => 'Неверная почта или пароль';

  @override
  String get errorEmailNotVerified => 'Подтвердите email — проверьте почту';

  @override
  String get errorEmailAlreadyExists => 'Этот email уже зарегистрирован';

  @override
  String get errorWrongPassword => 'Текущий пароль неверный';

  @override
  String get errorFeatureRequiresPaid => 'Эта функция требует платного тарифа';

  @override
  String get errorDeviceLimit =>
      'Достигнут лимит устройств — удалите устройство или обновите тариф';

  @override
  String get errorMobilePlanDesktopBlocked =>
      'Тариф Mobile нельзя использовать на десктопе';

  @override
  String get errorTextTooLong =>
      'Текст слишком длинный (максимум 5000 символов)';

  @override
  String get errorQuotaExceeded =>
      'Дневной лимит исчерпан — попробуйте завтра или обновите тариф';

  @override
  String errDailyLimitReply(int n) {
    return 'Вы использовали все бесплатные ответы на сегодня ($n). Возвращайтесь завтра или перейдите на безлимит.';
  }

  @override
  String errDailyLimitRefine(int n) {
    return 'Вы использовали все бесплатные улучшения текста на сегодня ($n). Возвращайтесь завтра или перейдите на безлимит.';
  }

  @override
  String errDailyLimitSummarize(int n) {
    return 'Вы использовали все бесплатные пересказы на сегодня ($n). Возвращайтесь завтра или перейдите на безлимит.';
  }

  @override
  String errDailyLimitExplain(int n) {
    return 'Вы использовали все бесплатные объяснения на сегодня ($n). Возвращайтесь завтра или перейдите на безлимит.';
  }

  @override
  String get errorRateLimit => 'Слишком много запросов — подождите немного';

  @override
  String get errorMaintenance => 'Сервис на техническом обслуживании';

  @override
  String get errorNetwork => 'Нет подключения к интернету';

  @override
  String get glossaryErrSyncFailed =>
      'Не удалось синхронизировать словарь — проверьте подключение';

  @override
  String glossaryErrLimitReached(int max) {
    return 'Словарь заполнен (максимум $max записей)';
  }

  @override
  String get glossaryErrSourceTargetRequired =>
      'Источник и перевод обязательны';

  @override
  String get planFree => 'Бесплатно';

  @override
  String get planPro => 'Pro';

  @override
  String get planMobile => 'Mobile';

  @override
  String get planTrial => 'Пробный';

  @override
  String usageRequests(int used, int limit) {
    return '$used/$limit запросов';
  }

  @override
  String usageCharacters(int used, int limit) {
    return '$used/$limit символов';
  }

  @override
  String trialEndsInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'дня',
      many: 'дней',
      few: 'дня',
      one: 'день',
    );
    return 'Пробный период заканчивается через $days $_temp0';
  }

  @override
  String get trialEndsToday => 'Пробный период заканчивается сегодня';

  @override
  String get trialEndsTomorrow => 'Пробный период заканчивается завтра';

  @override
  String get trialUpgradeNow => 'Обновить сейчас';

  @override
  String get trialAlreadyUsed =>
      'Вы уже использовали бесплатный пробный период';

  @override
  String get subscriptionExpiredBanner => 'Срок вашей подписки истёк';

  @override
  String get subscriptionExpiredRenew => 'Продлить';

  @override
  String subscriptionEndsOn(String date) {
    return 'Заканчивается $date';
  }

  @override
  String get planMobileSubscription => 'Подписка Mobile';

  @override
  String get planProSubscription => 'Подписка Pro';

  @override
  String get discountFirstMonth => '−50% в первый месяц';

  @override
  String get accountBannedTitle => 'Аккаунт заблокирован';

  @override
  String get accountBannedBody =>
      'Ваш аккаунт TransKey был заблокирован. Если вы считаете это ошибкой, свяжитесь со службой поддержки.';

  @override
  String get accountBannedContact => 'Связаться с поддержкой';

  @override
  String get accountBannedLogout => 'Выйти';

  @override
  String get historyTitle => 'История';

  @override
  String get historySearchHint => 'Поиск по истории...';

  @override
  String get historyFilterAll => 'Все';

  @override
  String get historyFilterFavorites => '★ Избранное';

  @override
  String get historyFilterLocked => '🔒 Заблокированные';

  @override
  String get historyMenuClearAll => 'Очистить всё';

  @override
  String get historyMenuKeepFavorites => 'Оставить только избранное';

  @override
  String get historyClearDialogTitle => 'Очистить историю';

  @override
  String get historyClearDialogBody =>
      'Удалить всю историю? Заблокированные записи сохранятся.';

  @override
  String get historyKeepFavDialogBody =>
      'Удалить все записи, не отмеченные как избранные? Заблокированные записи сохранятся.';

  @override
  String get historyDetailSourceLabel => 'Источник';

  @override
  String get historyDetailTranslationLabel => 'Перевод';

  @override
  String get historyDetailRomanizationLabel => 'Латинизация';

  @override
  String get historyDetailFavoriteBadge => '★ Избранное';

  @override
  String get historyDetailLockedBadge => '🔒 Заблокировано';

  @override
  String get historyDetailCopyTranslation => 'Скопировать\nперевод';

  @override
  String get historyDetailCopySource => 'Скопировать\nисточник';

  @override
  String get historyDetailUnfavorite => 'Убрать из избранного';

  @override
  String get historyDetailFavoriteAction => 'В избранное';

  @override
  String get historyDetailUnlock => 'Разблокировать';

  @override
  String get historyDetailLockAction => 'Заблокировать';

  @override
  String get historyDetailTtsLabel => 'TTS';

  @override
  String glossaryTitle(int count, int max) {
    return 'Словарь ($count/$max)';
  }

  @override
  String get glossarySync => 'Синхронизировать';

  @override
  String get glossaryDeleteTitle => 'Удалить запись';

  @override
  String glossaryDeleteBody(String source) {
    return 'Удалить \"$source\"?';
  }

  @override
  String glossaryLimitReached(int max) {
    return 'Достигнут лимит словаря ($max)';
  }

  @override
  String get glossarySourceTargetRequired => 'Источник и перевод обязательны';

  @override
  String get glossarySyncFailed => 'Не удалось синхронизировать словарь';

  @override
  String get glossaryEditTitle => 'Изменить запись';

  @override
  String get glossaryAddTitle => 'Добавить запись';

  @override
  String get glossarySourceLabel => 'Источник';

  @override
  String get glossarySourceHint => 'Слово или фраза';

  @override
  String get glossaryTargetLabel => 'Перевод';

  @override
  String get glossaryTargetHint => 'Перевод';

  @override
  String get glossaryNamesLabel => 'Имена в словаре — нажмите для вставки';

  @override
  String get glossaryIsNameLabel => 'Это имя человека';

  @override
  String get glossaryIsNameHint =>
      'Помогает голосовому вводу распознать имя и сохраняет его без изменений при переводе.';

  @override
  String get upgradeScreenTitle => 'Обновить TransKey';

  @override
  String get upgradeChooseYourPlan => 'Выберите свой тариф';

  @override
  String get upgradeUnlockFullPower => 'Раскройте полную мощь TransKey';

  @override
  String get upgradeCurrentLabel => 'Текущий';

  @override
  String get upgradePopularBadge => 'Популярно';

  @override
  String get upgradeTryFreeDays => 'Попробуйте бесплатно 7 дней';

  @override
  String upgradeTrialActivated(String info) {
    return 'Пробный период активирован! $info';
  }

  @override
  String get upgradeTrialActivateFailed =>
      'Не удалось активировать пробный период';

  @override
  String get upgradeCheckoutFailed => 'Не удалось открыть оплату';

  @override
  String get upgradeMobileSubtitle => 'Все функции, только мобильно';

  @override
  String get upgradeProSubtitle => 'Все функции, все платформы';

  @override
  String get upgradeFreeFeat1 => 'Перевод';

  @override
  String get upgradeFreeFeat2 => '20 запросов/день';

  @override
  String get upgradeFreeFeat3 => '2000 символов/день';

  @override
  String get upgradeFreeFeat4 => 'Словарь';

  @override
  String get upgradeMobileFeat1 => 'Все функции';

  @override
  String get upgradeMobileFeat2 => 'iOS и Android';

  @override
  String get upgradeMobileFeat3 => 'Без ограничений';

  @override
  String get upgradeProFeat1 => 'Все функции';

  @override
  String get upgradeProFeat2 => 'Все платформы';

  @override
  String get upgradeProFeat3 => 'Десктоп + мобильный';

  @override
  String get upgradeFeatureColumn => 'Функция';

  @override
  String get upgradeFooterHint =>
      '📱 Mobile: выгоднее, если вы пользуетесь только телефоном\n💻 Pro: работает и на телефоне, и на десктопе';

  @override
  String get comparisonReplyTranslate => 'Перевод ответа';

  @override
  String get comparisonMobileApps => '📱 iOS и Android';

  @override
  String get comparisonDesktop => '💻 Десктоп';

  @override
  String nudgeUnlock(String feature) {
    return 'Разблокировать $feature';
  }

  @override
  String get nudgeMobileCopy =>
      'Перейдите на Pro, чтобы пользоваться этой функцией\nна всех платформах.';

  @override
  String get nudgeChoosePlan => 'Выберите тариф, подходящий именно вам.';

  @override
  String get nudgeMaybeLater => 'Может, позже';

  @override
  String get nudgeMobileTitle => '📱 Mobile';

  @override
  String get nudgeProTitle => '💻 Pro';

  @override
  String get nudgeUpgradeToPro => 'Перейти на Pro';

  @override
  String get nudgeUpgradeToProSubtitle =>
      'Используйте на всех платформах — десктоп + мобильный';

  @override
  String nudgePriceMobile(String price) {
    return '$price/мес';
  }

  @override
  String nudgePriceProMonthly(String price) {
    return '$price/мес';
  }

  @override
  String get onboardWelcomeTitle => 'Добро пожаловать в TransKey';

  @override
  String get onboardWelcomeSubtitle =>
      'Переводите текст в реальном времени на\nболее чем 20 языков мгновенно.';

  @override
  String get onboardChooseTitle => 'Выберите ваш язык';

  @override
  String get onboardChooseSubtitle =>
      'Выберите предпочитаемый целевой язык.\nВы можете изменить его в любое время в настройках.';

  @override
  String get onboardStartedTitle => 'Начнём';

  @override
  String get onboardStartedSubtitle =>
      'Войдите или создайте бесплатный аккаунт,\nчтобы начать переводить прямо сейчас.';

  @override
  String get onboardGetStarted => 'Начать';

  @override
  String get guideTitle => 'Как использовать';

  @override
  String get guidePlanCompareTitle => 'Функции по тарифу';

  @override
  String get guidePlanFreeLabel => 'Бесплатно';

  @override
  String get guidePlanPaidLabel => 'Платно';

  @override
  String get guidePlanFreeItems => 'Перевод\nСловарь';

  @override
  String get guidePlanPaidItems =>
      'Сканирование камерой\nСканирование экрана\nКраткое изложение\nУлучшение\nОбъяснение\nОтветить\nТональность\nФонетика';

  @override
  String get guideSectionFree => 'Бесплатные функции';

  @override
  String get guideSectionPaid => 'Платные функции';

  @override
  String get guideFreeBadge => 'Бесплатно';

  @override
  String get guidePaidBadge => 'Платно';

  @override
  String get guideInputPaidBadge => 'Платно';

  @override
  String get guideFeatureGlossary => 'Словарь';

  @override
  String get guideFeatureGlossarySubtitle =>
      'Сохраните свои переводы, которые всегда будут использоваться первыми';

  @override
  String get guideInputGlossaryTitle => 'Из вкладки Словарь';

  @override
  String get guideInputGlossaryDesc =>
      'Откройте вкладку Словарь и добавьте пары слов. TransKey будет использовать ваши переводы первыми при встрече этих слов.';

  @override
  String get guideFeatureCamera => 'Сканирование камерой';

  @override
  String get guideFeatureCameraSubtitle =>
      'Сфотографируйте текст для перевода - вывески, меню, книги';

  @override
  String get guideInputCameraTitle => 'Нажмите кнопку камеры';

  @override
  String get guideInputCameraDesc =>
      'Нажмите иконку камеры вверху главного экрана. Направьте телефон на текст, сделайте фото - перевод появится прямо на снимке.';

  @override
  String get guideInputVoiceTitle => 'Говорите для ввода текста';

  @override
  String get guideInputVoiceDesc =>
      'На главном экране нажмите кнопку микрофона и говорите. Ваша речь будет преобразована в текст и автоматически переведена.';

  @override
  String get guideSubtitle => 'Все способы получения текста для каждой функции';

  @override
  String get guideIntroTitle =>
      'Для получения текста не требуются особые разрешения.';

  @override
  String get guideIntroBody =>
      'Каждая функция считывает текст только после того, как вы что-то намеренно сделали — скопировали текст, отсканировали экран, выбрали область, использовали системную кнопку «Поделиться» или нажали TransKey в меню выделения текста.';

  @override
  String get guideFeatureTranslate => 'Перевод';

  @override
  String get guideFeatureTranslateSubtitle => 'Исходный язык → целевой язык';

  @override
  String get guideFeatureSummary => 'Резюме';

  @override
  String get guideFeatureSummarySubtitle =>
      'Сжать длинный контент до нескольких пунктов';

  @override
  String get guideFeatureRefine => 'Улучшение';

  @override
  String get guideFeatureRefineSubtitle =>
      'Улучшить грамматику / ясность вашего черновика';

  @override
  String get guideFeatureExplain => 'Объяснение';

  @override
  String get guideFeatureExplainSubtitle =>
      'Получить простое объяснение сложного текста';

  @override
  String get guideFeatureReply => 'Ответ';

  @override
  String get guideFeatureReplySubtitle =>
      'Создать предложение ответа на целевом языке';

  @override
  String get guideInputCopyTitle => 'Скопируйте текст, затем нажмите на кнопку';

  @override
  String get guideInputCopyDesc =>
      'Скопируйте любой текст в любом приложении, затем нажмите плавающую кнопку и выберите действие.';

  @override
  String get guideInputOcrTitle => 'Сканировать весь экран';

  @override
  String get guideInputOcrDesc =>
      'Нажмите кнопку → Сканировать экран. TransKey сделает один снимок экрана и прочитает с него текст.';

  @override
  String get guideInputRegionTitle => 'Сканировать часть экрана';

  @override
  String get guideInputRegionDesc =>
      'Нажмите кнопку → Сканировать область. Обведите рамкой только ту часть, которую нужно перевести.';

  @override
  String get guideInputShareTitle => 'Через кнопку «Поделиться»';

  @override
  String get guideInputShareDesc =>
      'Внутри любого приложения выделите текст → нажмите «Поделиться» → выберите TransKey.';

  @override
  String guideInputMenuTitle(String feature) {
    return 'Из меню выделения текста → TransKey: $feature';
  }

  @override
  String guideInputMenuDesc(String feature) {
    return 'Выделите текст в любом приложении — появится всплывающее меню с «Копировать»/«Поделиться». Нажмите ⋮ для дополнительных опций и выберите TransKey: $feature.';
  }

  @override
  String get guideInputTypeTitle => 'Ввести свой текст';

  @override
  String get guideInputTypeDesc =>
      'Нажмите плавающую кнопку → Ввести свой текст, затем выберите нужное действие.';

  @override
  String guideInputKeyboardTitle(String feature) {
    return 'С клавиатуры TransKey → $feature';
  }

  @override
  String guideInputKeyboardDesc(String feature) {
    return 'Переключитесь на клавиатуру TransKey в любом приложении, введите сообщение, затем нажмите чип $feature над клавишами.';
  }

  @override
  String get voiceTooltip => 'Говорите, чтобы ввести';

  @override
  String get voiceListening => 'Слушаю…';

  @override
  String get voiceNeedsLang =>
      'Чтобы пользоваться голосом, задайте конкретный исходный язык';

  @override
  String get voicePermDenied => 'Доступ к микрофону запрещён';

  @override
  String get voiceUnsupported => 'Голосовой ввод недоступен на этом устройстве';

  @override
  String get voicePickSourceLang =>
      'Голосовому вводу нужен конкретный язык. Выберите исходный язык и снова нажмите микрофон.';

  @override
  String get paywallTitle => 'Достигнут дневной лимит';

  @override
  String get paywallBody =>
      'Вы исчерпали сегодняшнюю бесплатную квоту: 20 запросов / 2 000 символов. Посмотрите короткую рекламу, чтобы продолжить, или обновите тариф для безлимитного использования. Бесплатная квота обновляется в полночь.';

  @override
  String get paywallWatchAdCta => 'Посмотреть рекламу для продолжения';

  @override
  String get paywallWatchAdSub =>
      'Получайте дополнительные запросы и символы за каждую рекламу. Без ограничений на число реклам в день.';

  @override
  String get paywallUpgradeCta => 'Обновить — без лимитов, без рекламы';

  @override
  String paywallUpgradeSub(String price) {
    return 'От $price/month. Отменить можно в любой момент.';
  }

  @override
  String get paywallDismiss => 'Может, позже';

  @override
  String get paywallLoading => 'Загрузка…';

  @override
  String get paywallAdNotComplete =>
      'Реклама не была досмотрена — попробуйте снова, чтобы получить награду.';

  @override
  String get paywallCreditFailed =>
      'Не удалось начислить награду. Попробуйте снова через мгновение.';

  @override
  String get quotaWatchAd => '+ Посмотреть рекламу';

  @override
  String get quotaRewardGranted => 'Награда зачислена в сегодняшнюю квоту';

  @override
  String get historyEmpty => 'Истории переводов пока нет';

  @override
  String get glossaryEmpty => 'Словарь пуст';

  @override
  String get glossaryEmptyAddCta => 'Добавить запись';

  @override
  String get captureKeepaliveTitle => 'Окно быстрого повторного сканирования';

  @override
  String get captureKeepaliveHint =>
      'двойной тап по кнопке = повторное сканирование';

  @override
  String get captureKeepaliveExplain =>
      'После сканирования экрана сохраняйте разрешение на захват экрана активным, чтобы можно было дважды нажать кнопку (или снова выбрать «Сканировать экран») без системного запроса разрешения. Более длинное окно экономит нажатия, но индикатор трансляции остаётся видимым и слегка нагревает устройство.';

  @override
  String get bubbleIdleTitle => 'Bubble auto-stop';

  @override
  String get bubbleIdleExplain =>
      'Stop the floating bubble when you haven\'t used it for a while. Saves battery.';

  @override
  String get bubbleIdleOff => 'Never';

  @override
  String bubbleIdleMinutes(int count) {
    return '$count min';
  }

  @override
  String get captureKeepaliveOff => 'Выкл.';

  @override
  String get captureKeepaliveOffHint =>
      'Каждое сканирование снова запрашивает разрешение. Лучше для приватности / аккумулятора.';

  @override
  String get captureKeepaliveDefaultHint =>
      'Рекомендуется — баланс между скоростью повторного сканирования и аккумулятором.';

  @override
  String get captureKeepaliveShortHint =>
      'Меньше времени трансляции, но чаще запросы разрешения.';

  @override
  String get captureKeepaliveLongHint =>
      'Максимальная скорость повторного сканирования. Индикатор трансляции остаётся включён дольше.';

  @override
  String captureKeepaliveMinutes(int count) {
    return '$count мин';
  }

  @override
  String get cameraTitle => 'Камера';

  @override
  String get cameraCapture => 'Снять';

  @override
  String get cameraRetake => 'Переснять';

  @override
  String get cameraRetranslate => 'Перевести снова';

  @override
  String get cameraCopyAll => 'Копировать всё';

  @override
  String get cameraListView => 'Список';

  @override
  String get cameraNoText => 'Текст не обнаружен. Попробуйте снова.';

  @override
  String get cameraTapShowTranslations => 'Нажмите, чтобы показать перевод';

  @override
  String get cameraLowQuality => 'Низкое качество';

  @override
  String get cameraConfidenceCaution => 'Проверьте';

  @override
  String get cameraConfidenceUnreliable => 'Ненадёжно';

  @override
  String get cameraHoldSteady => 'Держите ровно';

  @override
  String get cameraPausedTitle => 'Камера приостановлена';

  @override
  String get cameraPausedTapToResume => 'Нажмите, чтобы возобновить';

  @override
  String get cameraWaitFocus => 'Подождите фокусировку, держите ровно';

  @override
  String get cameraCopyTranslation => 'Копировать перевод';

  @override
  String get cameraCopyOriginal => 'Копировать оригинал';

  @override
  String get cameraRetryBlock => 'Перевести снова';

  @override
  String get cameraSaveBlock => 'Сохранить в разговорник';

  @override
  String get cameraSavingPhrasebook => 'Сохранение…';

  @override
  String get cameraBlockRetrying => 'Повторный перевод…';

  @override
  String get cameraRetryUnchanged =>
      'Нового перевода нет. Проверьте язык оригинала или используйте более чёткое изображение.';

  @override
  String get cameraRetryFailed =>
      'Не удалось перевести повторно. Текущий результат сохранён.';

  @override
  String cameraBatchProgress(int current, int total) {
    return 'Перевод $current из $total…';
  }

  @override
  String get cameraSaveNoteLabel => 'Добавить заметку (необязательно)';

  @override
  String get cameraSaveNoteHint => 'напр., рядом с отелем, очень острое';

  @override
  String get cameraSaveSkipNote => 'Пропустить';

  @override
  String get cameraCopyLineHeader => 'КОПИРОВАТЬ СТРОКУ';

  @override
  String get cameraSignStoreName => 'Название магазина';

  @override
  String get cameraSignPhone => 'Номер телефона';

  @override
  String get cameraSignAddress => 'Адрес';

  @override
  String get cameraShare => 'Поделиться';

  @override
  String get cameraShareSubject => 'Переведено в TransKey';

  @override
  String get cameraShareFailed => 'Не удалось поделиться. Попробуйте снова.';

  @override
  String get cameraTranslating => 'Перевод...';

  @override
  String get cameraTranslate => 'Перевести';

  @override
  String get cameraPermission =>
      'Для использования этой функции требуется разрешение камеры.';

  @override
  String get cameraSettingsTitle => 'Настройки камеры';

  @override
  String get cameraSettingsReset => 'Сбросить';

  @override
  String get cameraSettingsConfidence => 'Скрывать нечёткий текст';

  @override
  String get cameraSettingsConfidenceHint =>
      'Скрывает текст, который камера читает нечётко. Выше = строже — чище результат, но может пропустить бледный текст.';

  @override
  String get cameraOriginalLabel => 'Оригинал';

  @override
  String get cameraSettingsHideLow => 'Скрыть блоки низкого качества';

  @override
  String get cameraSettingsHideLowHint =>
      'Также скрывать блоки выше порога, но ниже уровня предупреждения. Для чистых документов.';

  @override
  String get cameraSettingsShowOriginal => 'Показывать исходный текст';

  @override
  String get cameraSettingsShowOriginalHint =>
      'Всегда показывать исходный текст под каждой карточкой перевода.';

  @override
  String get cameraSettingsOpacity => 'Непрозрачность наложения';

  @override
  String get cameraSettingsOpacityHint =>
      'Прозрачность фона карточки. Меньше = фото сзади видно лучше.';

  @override
  String get cameraSettingsFontScale => 'Размер шрифта';

  @override
  String get cameraSettingsFontScaleHint =>
      'Увеличить переведённый текст. Текст может выходить за пределы пузыря.';

  @override
  String get cameraSettingsPrimaryColor => 'Единый цвет оверлея';

  @override
  String get cameraSettingsPrimaryColorHint =>
      'Использовать один цвет для всех карточек вместо определения цвета из фото.';

  @override
  String get cameraSceneAuto => 'Авто';

  @override
  String get cameraSceneDocument => 'Документ';

  @override
  String get cameraSceneMenu => 'Меню';

  @override
  String get cameraSceneSign => 'Вывеска';

  @override
  String get cameraSceneScreenshot => 'Скриншот';

  @override
  String get cameraSceneManga => 'Комикс';

  @override
  String get cameraSceneOther => 'Другое';

  @override
  String get cameraScenePickerTitle => 'Что вы хотите захватить?';

  @override
  String get cameraScenePickerHint =>
      'Сначала выберите режим для более точного результата. Вы можете переключиться из панели выбора ниже.';

  @override
  String get cameraSceneAutoDesc => 'Автоматически выбирает лучший режим';

  @override
  String get cameraSceneMangaDesc =>
      'Манга / маньхва / маньхуа / комикс - одна карточка на каждое облачко';

  @override
  String get cameraSceneMenuDesc =>
      'Меню ресторана - пропускает очевидные цены';

  @override
  String get cameraSceneSignDesc => 'Витрины, вывески, баннеры';

  @override
  String get cameraSceneDocumentDesc => 'Официальные документы, книги, бумаги';

  @override
  String get cameraSceneScreenshotDesc => 'Скриншот приложения или веб-сайта';

  @override
  String get mangaNoDialogue => 'Диалог не найден';

  @override
  String get splittingItems => 'Разделение элементов…';

  @override
  String cameraDetected(String scene) {
    return 'Обнаружено: $scene';
  }

  @override
  String get cameraWhatIsThis => 'Что это?';

  @override
  String get cameraWhatIsThisHint =>
      'Коснитесь текста в предпросмотре, чтобы спросить';

  @override
  String get cameraExplainTitle => 'Что это?';

  @override
  String get cameraEditTextTitle => 'Изменить текст';

  @override
  String get cameraReExplain => 'Объяснить заново';

  @override
  String get cameraExplainEmpty => 'Объяснение недоступно.';

  @override
  String get cameraExplainStaleBadge =>
      'Сохранено офлайн — может быть устаревшим';

  @override
  String get cameraExplainError =>
      'Не удалось получить объяснение. Повторите попытку.';

  @override
  String get cameraExplainDisclaimer =>
      'Только для справки — реальное значение может отличаться';

  @override
  String get phrasebookTitle => 'Разговорник';

  @override
  String get phrasebookEmpty =>
      'Разговорник пуст. Используйте камеру, чтобы распознать текст, затем нажмите Сохранить.';

  @override
  String get phrasebookSave => 'Сохранить';

  @override
  String get phrasebookSaved => 'Сохранено';

  @override
  String get phrasebookSaveFailed => 'Не удалось сохранить. Повторите попытку.';

  @override
  String get phrasebookTitleTooLong =>
      'Заголовок слишком длинный (макс. 1000 символов). Сократите и повторите.';

  @override
  String get phrasebookDelete => 'Удалить';

  @override
  String get phrasebookDeleteConfirm => 'Удалить из разговорника?';

  @override
  String get phrasebookDeleted => 'Удалено';

  @override
  String get phrasebookNote => 'Заметка';

  @override
  String get phrasebookNoteHint => 'напр.: заказано в ... — слишком остро';

  @override
  String get phrasebookNoteSave => 'Сохранить заметку';

  @override
  String get phrasebookCopy => 'Копировать';

  @override
  String get phrasebookViewAll => 'Открыть разговорник';

  @override
  String get phrasebookCategoryAll => 'Все';

  @override
  String get phrasebookCategoryMenu => 'Меню';

  @override
  String get phrasebookCategoryPlace => 'Место';

  @override
  String get phrasebookCategoryDocument => 'Документ';

  @override
  String get phrasebookCategoryOther => 'Другое';

  @override
  String get phrasebookCategoryChange => 'Изменить категорию';

  @override
  String get cameraTipsTitle => 'Советы по камере';

  @override
  String get cameraTipsGotIt => 'Понятно';

  @override
  String get cameraTip1Title => 'Выберите режим';

  @override
  String get cameraTip1Body =>
      'Выберите, что вы сканируете, для лучшего результата: меню, вывеску, документ — или Auto для всего.';

  @override
  String get cameraTip2Title => 'Выберите языки';

  @override
  String get cameraTip2Body =>
      'Укажите язык, который читаете, и язык перевода (вверху слева). Если вывеска или текст распознаются плохо, выберите язык чтения вместо Auto.';

  @override
  String get cameraTip3Title => 'Спросите «Что это?»';

  @override
  String get cameraTip3Body =>
      'Удерживайте результат, чтобы узнать, что это за блюдо или место — и услышать, как это произносится.';

  @override
  String get cameraTip4Title => 'Перетащите для удаления';

  @override
  String get cameraTip4Body =>
      'Перетащите карточку в корзину внизу, чтобы удалить ненужные блоки.';

  @override
  String get cameraTip5Title => 'Сканируйте фото из галереи';

  @override
  String get cameraTip5Body =>
      'Нажмите значок галереи рядом с кнопкой съёмки, чтобы перевести фото из телефона.';

  @override
  String get upgradePurchaseSuccess => 'Подписка активирована. Наслаждайтесь!';

  @override
  String get upgradeRestoreSuccess =>
      'Покупки восстановлены — подписка активна.';

  @override
  String get upgradeRestoreNothing =>
      'Прошлые покупки для восстановления не найдены.';

  @override
  String get upgradePickProPeriod => 'Выберите план Pro';

  @override
  String get upgradePickMobilePeriod => 'Выберите план Mobile';

  @override
  String get upgradeRestoreButton => 'Восстановить покупки';

  @override
  String get upgradeSubscriptionTerms =>
      'Подписки продлеваются автоматически, если их не отменить. Оплата списывается с вашего аккаунта App Store или Google Play при подтверждении покупки, и подписка продлевается, если вы не отмените её не менее чем за 24 часа до окончания текущего периода. Вы можете управлять подпиской или отменить её в любое время в настройках аккаунта магазина.';

  @override
  String get subscriptionManageButton => 'Управление подпиской';

  @override
  String get subscriptionStoreManaged =>
      'Ваша подписка управляется через App Store или Google Play. Нажмите ниже, чтобы просмотреть, изменить или отменить её.';

  @override
  String get homeTagline => 'Переводи · Резюмируй · Объясняй';

  @override
  String get historyEmptyTagline => 'Ваши переводы появятся здесь';

  @override
  String get glossaryEmptyTagline =>
      'Сохраняйте часто используемые термины для точных имён';

  @override
  String get quotaTodayUsage => 'Использование сегодня';

  @override
  String get quotaWallTitle => 'Вы исчерпали дневную квоту';

  @override
  String get quotaWallBody =>
      'Посмотрите короткое видео, чтобы получить больше переводов сейчас, или повысьте тариф для безлимитного использования.';

  @override
  String get quotaWallWatchAdCta => 'Смотреть рекламу за переводы';

  @override
  String get quotaWallUpgradeCta => 'Повысить до безлимита';

  @override
  String get quotaWallCloseCta => 'Позже';

  @override
  String get guideScreenshotTipTitle => 'Скриншот без пузыря';

  @override
  String get guideScreenshotTipBody =>
      'Нажмите на пузырь, чтобы открыть меню, затем нажмите значок камеры в правом нижнем углу. Пузырь скроется на несколько секунд, чтобы вы сделали чистый скриншот, а потом вернётся сам.';

  @override
  String get accountDeleteButton => 'Удалить аккаунт';

  @override
  String get accountDeleteTitle => 'Удалить аккаунт?';

  @override
  String get accountDeleteWarning =>
      'Ваш аккаунт и все связанные данные (история, разговорник, устройства) будут удалены без возможности восстановления. Если у вас есть активная подписка, сначала отмените её в магазине приложений.';

  @override
  String get accountDeleteConfirm => 'Удалить навсегда';

  @override
  String get accountDeleteFailed =>
      'Не удалось удалить аккаунт. Попробуйте ещё раз.';

  @override
  String get continueWithApple => 'Продолжить с Apple';

  @override
  String get appleSignInFailed =>
      'Не удалось войти через Apple. Попробуйте ещё раз.';

  @override
  String get pasteTranslate => 'Вставить и перевести';

  @override
  String get setupHubTitle => 'Настройка TransKey';

  @override
  String get setupHubSubtitle =>
      'Включите эти две вещи, и TransKey будет работать в любом приложении.';

  @override
  String get setupHubAllDoneBody =>
      'Всё включено. TransKey готов к работе в любом приложении.';

  @override
  String get setupTaskButtonTitle => 'Кнопка TransKey';

  @override
  String get setupTaskButtonBody =>
      'Маленькая кнопка, которая держится поверх экрана. Вы переводите, не выходя из открытого приложения.';

  @override
  String get setupTaskKeyboardTitle => 'Клавиатура TransKey';

  @override
  String get setupTaskKeyboardBody =>
      'Переводите прямо в сообщении, пока его пишете.';

  @override
  String get setupStateDone => 'Готово';

  @override
  String get setupStateOff => 'Пока не включено';

  @override
  String get setupStateButtonPaused => 'Разрешено, но не показывается';

  @override
  String get setupStateKeyboardNotUsed => 'Включена, но не используется';

  @override
  String get setupStateUnknown => 'Пока не удалось проверить';

  @override
  String get setupOpenSystemSettings => 'Открыть настройки телефона';

  @override
  String get setupNoWorries =>
      'Если остановиться сейчас, ничего не сломается. Переводить внутри приложения по-прежнему можно.';

  @override
  String get setupButtonWhy =>
      'Кнопка TransKey держится поверх других приложений. Вы переводите сообщение, не закрывая его. Сначала телефон должен это разрешить.';

  @override
  String get setupMockAppsTitle => 'Показывать поверх других приложений';

  @override
  String get setupButtonListHint =>
      'В списке все приложения телефона по алфавиту. Прокрутите до буквы T или воспользуйтесь строкой поиска сверху.';

  @override
  String get setupButtonStep1 => 'Найдите TransKey в списке';

  @override
  String get setupButtonStep2 => 'Нажмите на TransKey';

  @override
  String get setupButtonStep3 => 'Включите переключатель и вернитесь сюда';

  @override
  String get setupKeyboardWhy =>
      'С клавиатурой TransKey вы переводите сообщение прямо во время написания, не переключаясь между приложениями.';

  @override
  String get setupMockKeyboardsTitle => 'Экранные клавиатуры';

  @override
  String get setupKeyboardListHint =>
      'На телефоне название показывается как TransKey Keyboard.';

  @override
  String get setupKeyboardStep1 => 'Найдите строку TransKey Keyboard';

  @override
  String get setupKeyboardStep2 => 'Включите переключатель и вернитесь сюда';

  @override
  String get setupKeyboardWarning =>
      'Сначала телефон покажет предупреждение. Нажмите OK, чтобы продолжить. Такой вопрос телефон задаёт про любую клавиатуру.';

  @override
  String get setupKeyboardPickTitle => 'Почти всё';

  @override
  String get setupKeyboardPickBody =>
      'Клавиатура включена. Ещё одно нажатие, и можно пользоваться.';

  @override
  String get setupKeyboardPickAction => 'Выбрать TransKey';

  @override
  String get setupKeyboardPickFallback =>
      'Окно выбора не открылось. Клавиатуру можно сменить и через маленький значок клавиатуры, который появляется во время набора.';

  @override
  String get setupNotYetTitle => 'Пока не включено';

  @override
  String get setupNotYetButtonBody =>
      'Скорее всего, TransKey не нашёлся в списке. В этот раз воспользуйтесь строкой поиска сверху и наберите TransKey.';

  @override
  String get setupNotYetKeyboardBody =>
      'Похоже, в предупреждении телефона была нажата Отмена. Это предупреждение обычное. В этот раз нажмите OK.';

  @override
  String get setupDoneTitle => 'Всё готово';

  @override
  String get setupDoneButtonBody =>
      'Кнопка TransKey теперь на экране. Скопируйте любой текст, нажмите на кнопку и выберите, что сделать.';

  @override
  String get setupDoneKeyboardBody =>
      'Теперь можно переводить прямо во время набора в любом приложении.';

  @override
  String get setupDoneAction => 'Готово';

  @override
  String get setupIosStep1 => 'Откройте Настройки, затем Основные';

  @override
  String get setupIosStep2 => 'Нажмите Клавиатура, затем Клавиатуры';

  @override
  String get setupIosStep3 => 'Нажмите Новые клавиатуры и выберите TransKey';

  @override
  String get setupIosStep4 =>
      'Нажмите на TransKey ещё раз и включите Полный доступ';

  @override
  String get setupIosFullAccessNote =>
      'Полный доступ нужен, чтобы клавиатура выходила в интернет и переводила. Без него клавиатура всё равно печатает как обычно.';

  @override
  String get setupBannerTitle => 'TransKey ещё не настроен';

  @override
  String get setupBannerAction => 'Завершить настройку';

  @override
  String get updateBannerTitle => 'Доступна новая версия TransKey';

  @override
  String get updateBannerAction => 'Обновить';

  @override
  String get ttsNatural => 'Естественный голос (онлайн)';

  @override
  String get ttsDevice => 'Голос устройства (офлайн)';

  @override
  String get ttsUnsupported => 'Для этого языка нет голоса в выбранном режиме.';

  @override
  String get ttsFailed =>
      'Не удалось прочитать. Проверьте подключение и повторите попытку.';

  @override
  String get undo => 'Отменить';

  @override
  String get setupQuickTitle => 'Ещё быстрее';

  @override
  String get setupQuickSubtitle =>
      'По желанию. Переводите только что скопированный текст одним нажатием, не открывая приложение.';

  @override
  String get setupQuickWidgetTitle => 'Панель перевода на главном экране';

  @override
  String get setupQuickWidgetBody =>
      'Небольшая панель на главном экране. Нажмите на неё, чтобы перевести скопированный текст или открыть камеру.';

  @override
  String get setupQuickTileTitle => 'Кнопка в быстрых настройках';

  @override
  String get setupQuickTileBody =>
      'Проведите пальцем вниз от верхнего края экрана и нажмите на кнопку, в любом приложении.';

  @override
  String get setupQuickAdd => 'Добавить';

  @override
  String get setupQuickAdded => 'Добавлено';

  @override
  String get setupQuickManualTitle => 'Добавьте сами';

  @override
  String get setupQuickWidgetStep1 =>
      'Нажмите и удерживайте пустое место на главном экране.';

  @override
  String get setupQuickWidgetStep2 =>
      'Выберите Виджеты, затем найдите TransKey.';

  @override
  String get setupQuickWidgetStep3 =>
      'Нажмите на него или перетащите на главный экран.';

  @override
  String get setupQuickTileStep1 =>
      'Проведите пальцем вниз от верхнего края экрана, чтобы открыть быстрые настройки.';

  @override
  String get setupQuickTileStep2 =>
      'Нажмите кнопку изменения (на большинстве телефонов это карандаш).';

  @override
  String get setupQuickTileStep3 =>
      'Найдите TransKey и перетащите вверх, к остальным кнопкам.';
}
