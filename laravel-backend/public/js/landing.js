(() => {
    const target = document.querySelector('[data-rotating-sport]');
    if (!target) return;

    const sports = ['أندية رياضية', 'بادل', 'كرة قدم', 'تنس', 'سباحة']
        .map(sport => `${sport} ... ؟`);
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    let timer;
    let frame;
    let sportIndex = 0;

    function rotate() {
        target.classList.add('is-leaving');
        timer = window.setTimeout(() => {
            sportIndex = (sportIndex + 1) % sports.length;
            target.textContent = sports[sportIndex];
            target.classList.remove('is-leaving');
            target.classList.add('is-entering');
            // Paint the new word below its resting position before fading it in.
            frame = window.requestAnimationFrame(() => {
                frame = window.requestAnimationFrame(() => {
                    target.classList.remove('is-entering');
                    timer = window.setTimeout(rotate, 2150);
                });
            });
        }, 150);
    }

    function restart() {
        window.clearTimeout(timer);
        window.cancelAnimationFrame(frame);
        sportIndex = 0;
        target.textContent = sports[0];
        target.classList.remove('is-leaving', 'is-entering');
        if (!reducedMotion.matches && !document.hidden) {
            timer = window.setTimeout(rotate, 2000);
        }
    }

    reducedMotion.addEventListener('change', restart);
    document.addEventListener('visibilitychange', restart);
    restart();
})();
