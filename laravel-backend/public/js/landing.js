(() => {
    const target = document.querySelector('[data-rotating-sport]');
    const slides = Array.from(document.querySelectorAll('[data-sport-photos] img'));
    if (!target || slides.length < 2) return;

    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    const ready = new WeakMap();
    let timer;
    let frame;
    let sportIndex = 0;
    let generation = 0;

    function load(slide) {
        if (!ready.has(slide)) {
            if (!slide.getAttribute('src')) slide.src = slide.dataset.src;
            ready.set(slide, slide.decode().then(() => true).catch(() => false));
        }
        return ready.get(slide);
    }

    function schedule() {
        const nextIndex = (sportIndex + 1) % slides.length;
        const nextReady = load(slides[nextIndex]);
        timer = window.setTimeout(() => rotate(nextIndex, nextReady), 3000);
    }

    async function rotate(nextIndex, nextReady) {
        const currentGeneration = generation;
        const loaded = await nextReady;
        if (currentGeneration !== generation) return;
        if (nextIndex === sportIndex) {
            schedule();
            return;
        }
        if (!loaded) {
            // Keep the current pair visible and try the next sport later.
            const following = (nextIndex + 1) % slides.length;
            const followingReady = load(slides[following]);
            timer = window.setTimeout(() => rotate(following, followingReady), 3000);
            return;
        }

        target.classList.add('is-leaving');
        slides[nextIndex].classList.add('is-active');
        slides[nextIndex].removeAttribute('aria-hidden');
        slides[sportIndex].classList.remove('is-active');
        slides[sportIndex].setAttribute('aria-hidden', 'true');
        sportIndex = nextIndex;

        timer = window.setTimeout(() => {
            target.textContent = `${slides[sportIndex].dataset.sport} ... ؟`;
            target.classList.remove('is-leaving');
            target.classList.add('is-entering');
            frame = window.requestAnimationFrame(() => {
                frame = window.requestAnimationFrame(() => {
                    target.classList.remove('is-entering');
                    // Start the three-second hold once both fades have finished.
                    timer = window.setTimeout(schedule, 150);
                });
            });
        }, 150);
    }

    function restart() {
        generation++;
        window.clearTimeout(timer);
        window.cancelAnimationFrame(frame);
        target.classList.remove('is-leaving', 'is-entering');
        target.textContent = `${slides[sportIndex].dataset.sport} ... ؟`;
        if (!reducedMotion.matches && !document.hidden) schedule();
    }

    reducedMotion.addEventListener('change', restart);
    document.addEventListener('visibilitychange', restart);
    restart();
})();
