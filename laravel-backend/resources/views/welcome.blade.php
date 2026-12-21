<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#165d4b">
    <meta name="description" content="مضمار يقرّب لك الأندية والملاعب والباقات اللي تناسب يومك. حمّل التطبيق أو افتح مضمار على الويب.">
    <title>مضمار — رياضتك، على وقتك</title>
    <link rel="preload" href="{{ asset('fonts/mudmar/thmanyahsans-Regular.otf') }}" as="font" type="font/otf" crossorigin>
    <link rel="preload" href="{{ asset('fonts/mudmar/thmanyahsans-Bold.otf') }}" as="font" type="font/otf" crossorigin>
    <link rel="stylesheet" href="{{ asset('css/landing.css') }}?v={{ filemtime(public_path('css/landing.css')) }}">
</head>
<body>
    <a class="skip-link" href="#main">انتقل إلى المحتوى</a>
    <header class="site-header">
        <div class="container header-inner">
            <a class="wordmark" href="{{ route('home') }}" aria-label="مضمار — الرئيسية">مضمار</a>
            <nav class="section-nav" aria-label="التنقل الرئيسي">
                <a href="#about">عن مضمار</a>
                <a href="#features">المميزات</a>
                <a href="#download">حمّل التطبيق</a>
            </nav>
            <a class="web-cta" href="{{ $webAppUrl }}">افتح تطبيق الويب</a>
        </div>
    </header>

    <main id="main">
        <section class="hero" id="about" aria-labelledby="hero-title">
            <div class="container hero-grid">
                <div class="hero-copy">
                    <p class="eyebrow">من أول تمرين، إلى روتينك الجديد.</p>
                    <h1 id="hero-title" aria-label="تدور على أندية رياضية، بادل، كرة قدم، تنس، سباحة؟">
                        <span aria-hidden="true">تدور على<br><span class="hero-sport"><span class="hero-sport-name" data-rotating-sport>أندية رياضية ... ؟</span></span></span>
                    </h1>
                    <p class="hero-description">مضمار يقرّب لك الخيارات اللي تناسب يومك.</p>
                    <a class="web-cta web-cta--lime" href="{{ $webAppUrl }}">افتح تطبيق الويب</a>
                </div>
                <figure class="hero-photo">
                    <div class="hero-photo-slides" data-sport-photos>
                        @foreach ([
                            ['gym', 'أندية رياضية', 'رياضي أثناء تمارين القوة في النادي'],
                            ['padel', 'بادل', 'لاعب بادل أثناء تسديد الكرة في الملعب'],
                            ['football', 'كرة قدم', 'لاعب كرة قدم أثناء مراوغة الكرة'],
                            ['tennis', 'تنس', 'لاعبة تنس أثناء تسديد الكرة'],
                            ['swimming', 'سباحة', 'سبّاح أثناء التدريب في المسبح'],
                        ] as [$photo, $sport, $description])
                            @php
                                $photoPath = 'images/landing-'.$photo.'.jpg';
                                $photoUrl = asset($photoPath).'?v='.filemtime(public_path($photoPath));
                            @endphp
                            <img class="hero-photo-slide{{ $loop->first ? ' is-active' : '' }}" data-sport="{{ $sport }}"
                                @if ($loop->first) src="{{ $photoUrl }}" fetchpriority="high"
                                @else data-src="{{ $photoUrl }}" aria-hidden="true" @endif
                                alt="{{ $description }}" width="1122" height="1402">
                        @endforeach
                    </div>
                    <figcaption class="hero-location-card">
                        <span class="hero-location-icon" aria-hidden="true">
                            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M20 10c0 6-8 11-8 11S4 16 4 10a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="2.5"/></svg>
                        </span>
                        <span><strong>رياضتك أقرب لك</strong><span>اكتشف مكانك، وابدأ مشوارك.</span></span>
                    </figcaption>
                </figure>
            </div>
        </section>

        <section class="sports container" aria-labelledby="sports-title">
            <h2 id="sports-title">لكل رياضة، مضمار.</h2>
            <ul class="sports-list">
                @foreach (['أندية رياضية', 'بادل', 'كرة قدم', 'تنس', 'سباحة', 'والمزيد'] as $sport)
                    <li>{{ $sport }}</li>
                @endforeach
            </ul>
        </section>

        <section class="features container" id="features" aria-labelledby="features-title">
            <div class="features-intro">
                <h2 id="features-title">اختيار أوضح.<br>يوم أخف.</h2>
                <p>كل التفاصيل اللي تحتاجها،<br>قبل ما تختار مكانك.</p>
            </div>
            <ol class="feature-list">
                <li>
                    <span class="feature-number" aria-hidden="true">٠١</span>
                    <div><h3>قريب منك</h3><p>أندية وملاعب حولك، حسب موقعك ورياضتك.</p></div>
                </li>
                <li>
                    <span class="feature-number" aria-hidden="true">٠٢</span>
                    <div><h3>التفاصيل قدامك</h3><p>صور ومرافق وأسعار تساعدك تختار بوضوح.</p></div>
                </li>
                <li>
                    <span class="feature-number" aria-hidden="true">٠٣</span>
                    <div><h3>على مقاس يومك</h3><p>باقة للنادي أو موعد للملعب، حسب احتياجك.</p></div>
                </li>
            </ol>
        </section>

        <section class="download" id="download" aria-labelledby="download-title">
            <div class="container download-grid">
                <div class="download-copy">
                    <p class="eyebrow">تطبيق مضمار</p>
                    <h2 id="download-title">خذ مضمارك<br>معك.</h2>
                    <p class="download-description">خياراتك وحجوزاتك، أقرب لك.<br>حمّل التطبيق وخلّ الحركة جزء من يومك.</p>
                    <div class="store-badges" aria-label="تنزيل تطبيق مضمار">
                        @foreach (['Google Play' => $googlePlayUrl, 'App Store' => $appStoreUrl] as $store => $storeUrl)
                            @if ($storeUrl)
                                <a class="store-badge" href="{{ $storeUrl }}" aria-label="حمّل مضمار من {{ $store }}">
                                    <span>حمّل من</span><strong lang="en" dir="ltr">{{ $store }}</strong>
                                </a>
                            @else
                                <span class="store-badge store-badge--unavailable" aria-disabled="true" aria-label="{{ $store }} — قريبًا">
                                    <span>قريبًا على</span><strong lang="en" dir="ltr">{{ $store }}</strong>
                                </span>
                            @endif
                        @endforeach
                    </div>
                    <p class="platform-note">{{ $appStoreUrl && $googlePlayUrl ? 'متاح على iOS وAndroid' : 'تطبيق مضمار على iOS وAndroid' }}</p>
                </div>
                <div class="phone-stage">
                    <div class="phone-presentation">
                        <div class="phone-mockup">
                            <div class="phone-hardware" aria-hidden="true"><span></span><i></i></div>
                            <img src="{{ asset('images/app-home.png') }}" alt="لقطة من تطبيق مضمار تعرض البحث عن الأماكن الرياضية والفئات والأماكن المقترحة" width="390" height="844" loading="lazy" decoding="async">
                        </div>
                    </div>
                </div>
            </div>
        </section>
    </main>

    <footer class="site-footer">
        <div class="container">
            <div class="footer-grid">
                <div class="footer-brand">
                    <a class="wordmark" href="{{ route('home') }}" aria-label="مضمار — الرئيسية">مضمار</a>
                    <p class="footer-tagline">كل رياضة، ولها مضمار.</p>
                    <p class="footer-description">نقرّب لك الأماكن اللي تناسبك،<br>عشان يصير في يومك وقت للحركة.</p>
                </div>
                <nav class="footer-explore" aria-label="اكتشف مضمار">
                    <h2>اكتشف مضمار</h2>
                    <a href="#about">عن مضمار</a>
                    <a href="#features">ليش مضمار؟</a>
                    <a href="#download">حمّل التطبيق</a>
                </nav>
                <div class="footer-access">
                    <h2>مضمار، على كل أجهزتك.</h2>
                    <p>تجربتك الرياضية تبدأ بخطوة.</p>
                    <a class="web-cta web-cta--lime" href="{{ $webAppUrl }}">افتح تطبيق الويب</a>
                </div>
            </div>
            <div class="footer-bottom">
                <p>© {{ strtr((string) now()->year, array_combine(range(0, 9), ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'])) }} مضمار. جميع الحقوق محفوظة.</p>
                <nav class="footer-links" aria-label="روابط إضافية">
                    <a href="/privacy.html">سياسة الخصوصية</a>
                    <a href="/delete-account.html">حذف الحساب</a>
                    @foreach ($footerLinks as $label => $url)
                        <a href="{{ $url }}">{{ $label }}</a>
                    @endforeach
                </nav>
                <a class="footer-back-top" href="#about">العودة للأعلى ↑</a>
            </div>
        </div>
    </footer>
    <script src="{{ asset('js/landing.js') }}?v={{ filemtime(public_path('js/landing.js')) }}" defer></script>
</body>
</html>
