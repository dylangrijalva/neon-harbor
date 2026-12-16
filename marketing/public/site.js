const $ = (selector) => document.querySelector(selector);
const all = (selector) => [...document.querySelectorAll(selector)];
const header = $('header');
const menu = $('#menu-toggle');
const links = all('#links a');

function toggleMenu(open) {
  header.classList.toggle('expanded', open);
  menu.setAttribute('aria-expanded', String(open));
  menu.setAttribute('aria-label', open ? 'Close navigation' : 'Open navigation');
  menu.querySelector('use').setAttribute('href', open ? '#close' : '#menu');
}
menu.onclick = () => toggleMenu(!header.classList.contains('expanded'));
document.addEventListener('click', (event) => {
  if (!menu.contains(event.target)) toggleMenu(false);
});
document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && header.classList.contains('expanded')) {
    toggleMenu(false);
    menu.focus();
  }
});

function updateNav() {
  header.classList.toggle('scrolled', scrollY > 32);
  const current =
    links.findLast((a) => $(a.hash).getBoundingClientRect().top <= innerHeight * 0.35) || links[0];
  for (const link of links) {
    link.classList.toggle('current', current === link);
    if (current === link) link.setAttribute('aria-current', 'location');
    else link.removeAttribute('aria-current');
  }
}
window.addEventListener('scroll', updateNav, { passive: true });
window.addEventListener('resize', updateNav);
updateNav();

for (const dialog of all('dialog')) {
  dialog.querySelector('.close').onclick = () => dialog.close();
  dialog.addEventListener('click', (event) => {
    if (event.target !== dialog) return;
    const rect = dialog.getBoundingClientRect();
    if (
      event.clientX < rect.left ||
      event.clientX > rect.right ||
      event.clientY < rect.top ||
      event.clientY > rect.bottom
    )
      dialog.close();
  });
}

// Start audio only in response to a gesture. Never mix the theme with trailer audio.
const theme = $('#theme');
const sound = $('#sound');
const cinema = $('#cinema');
const trailer = $('video');
theme.volume = 0.45;
function updateSound() {
  sound.setAttribute('aria-pressed', String(!theme.paused));
  sound.title = theme.paused ? 'Play game music' : 'Pause game music';
  sound.setAttribute('aria-label', sound.title);
  sound.querySelector('use').setAttribute('href', theme.paused ? '#silent' : '#loud');
}
async function playTheme() {
  try {
    await theme.play();
  } catch (error) {
    if (error.name === 'AbortError') return;
    $('.audio-error').textContent = 'Music unavailable. Try again in a moment.';
    setTimeout(() => ($('.audio-error').textContent = ''), 4000);
  }
}
theme.onplay = theme.onpause = updateSound;
sound.onclick = () => (theme.paused ? playTheme() : theme.pause());
let resumeMusic = false;
$('#watch').onclick = () => {
  resumeMusic = !theme.paused;
  theme.pause();
  cinema.showModal();
  trailer.currentTime = 0;
  // A browser may decline autoplay. Native controls remain available.
  trailer.play().catch(() => trailer.focus());
};
cinema.onclose = () => {
  trailer.pause();
  if (resumeMusic) playTheme();
};

// The artwork filenames use the same district indices as the playable world.
const destinations = [
  [
    'Red lanterns above a market gate',
    'Pick up a parcel from Aki amid the food stalls. When the courtyard opens at five, take the shortcut across the market.',
  ],
  [
    'Rain on the old workshops and machinery',
    'Follow the clank of the old machinery to Boiler Platform. Step into the workshop and look for a glint among the tools.',
  ],
  [
    'Violet arcade lights beside the elevated train',
    'Get out of the rain at Starlight Arcade. Take a turn at the cabinets, then see if a friend can beat your score.',
  ],
  [
    'Fishing boats beside Quay Station',
    'Walk past the boats to find Sola and finish your delivery. Bring a friend along for a shared reward.',
  ],
  [
    'A quiet underground station with green tile walls',
    'Follow the tiles down to Tunnel Exchange. Listen for the trains before heading into the hidden shops below the city.',
  ],
  [
    'A tree towering over Pavilion Halt',
    'Look for the Glasshouse behind the old trees. Between the flowers and the upstairs rooms, there’s plenty to uncover.',
  ],
  [$('#district img').alt, $('#district p').textContent],
  [
    'The sunset between two rail towers high above the bay',
    'Take the High Line up to the rooftops. Watch the sun sink behind the towers and find the relay on the terrace.',
  ],
];
const stops = all('[role=tab]');
const stations = $('.stations');
const horizontal = matchMedia('(max-width:680px)');
function syncStops() {
  stations.setAttribute('aria-orientation', horizontal.matches ? 'horizontal' : 'vertical');
}
syncStops();
horizontal.addEventListener('change', syncStops);
function visit(stop) {
  for (const tab of stops) {
    tab.setAttribute('aria-selected', String(tab === stop));
    tab.tabIndex = tab === stop ? 0 : -1;
  }
  const index = Number(stop.id.slice(4));
  const [alt, text] = destinations[index];
  $('#district').setAttribute('aria-labelledby', stop.id);
  $('#district img').src = '/assets/stills/Tour-line' + index + '.webp';
  $('#district img').alt = alt;
  $('#district h3').textContent = stop.textContent;
  $('#district p').textContent = text;
  if (horizontal.matches) {
    const offset = stop.getBoundingClientRect().left - stations.getBoundingClientRect().left;
    stations.scrollLeft += offset + (stop.offsetWidth - stations.clientWidth) / 2;
  }
}
stops.forEach((tab, i) => {
  tab.onclick = () => visit(tab);
  tab.onkeydown = (event) => {
    const direction = horizontal.matches ? ['ArrowLeft', 'ArrowRight'] : ['ArrowUp', 'ArrowDown'];
    const indices = { [direction[0]]: i - 1, [direction[1]]: i + 1, Home: 0, End: stops.length - 1 };
    if (!Object.hasOwn(indices, event.key)) return;
    event.preventDefault();
    const next = stops.at(indices[event.key] % stops.length);
    next.focus({ preventScroll: true });
    visit(next);
  };
});

const photos = all('.photos img');
const lightbox = $('#lightbox');
let activePhoto = 0;
function preview(index) {
  activePhoto = (index + photos.length) % photos.length;
  const photo = photos[activePhoto];
  $('#lightbox img').src = photo.src;
  $('#lightbox img').alt = photo.alt;
  $('.caption span').textContent = photo.alt;
}
photos.forEach((photo, index) => {
  const button = photo.parentElement;
  button.setAttribute('aria-label', 'Enlarge screenshot — ' + photo.alt);
  button.insertAdjacentHTML('beforeend', '<svg class="icon" aria-hidden="true"><use href="#expand"/></svg>');
  button.onclick = () => {
    preview(index);
    lightbox.showModal();
  };
});
$('#previous').onclick = () => preview(activePhoto - 1);
$('#next-photo').onclick = () => preview(activePhoto + 1);
lightbox.onkeydown = (e) => {
  if (e.key === 'ArrowLeft') preview(activePhoto - 1);
  if (e.key === 'ArrowRight') preview(activePhoto + 1);
};

// The HttpOnly cookie identifies this browser's signup. Never cache an email in the page.
const wishlist = $('#wishlist');
const buttons = all('[data-wishlist]');
const form = $('#signup');
const email = $('#email');
const error = $('#wish-error');
const remove = $('#remove');
let pending = false;
function renderWishlist(saved, removed = false) {
  for (const button of buttons) {
    button.classList.toggle('is-saved', saved);
    button.querySelector('span').textContent = saved ? 'Wishlisted' : button.dataset.wishlist;
  }
  $('#wish-title').textContent = saved ? 'You’re on the list!' : 'Wishlist Neon Harbor';
  $('#wish-info').textContent = saved
    ? 'You’re signed up for the Mac release announcement.'
    : removed
      ? 'Your signup has been removed.'
      : 'Get an email when the game launches on Mac.';
  form.hidden = saved;
  $('#saved').hidden = !saved;
  if (saved) form.reset();
}
for (const button of buttons) {
  button.dataset.wishlist = button.querySelector('span').textContent;
  button.setAttribute('aria-haspopup', 'dialog');
  button.onclick = () => {
    error.textContent = '';
    email.removeAttribute('aria-invalid');
    wishlist.showModal();
    (form.hidden ? $('#done') : email).focus();
  };
}
$('#done').onclick = () => wishlist.close();
email.oninput = () => {
  error.textContent = '';
  email.removeAttribute('aria-invalid');
};
async function changeSignup(method) {
  if (pending) return;
  pending = true;
  error.textContent = '';
  const joining = method === 'POST';
  const submit = form.querySelector('button');
  submit.disabled = remove.disabled = true;
  submit.querySelector('span').textContent = 'Saving…';
  try {
    const response = await fetch('/api/wishlist', {
      method,
      signal: AbortSignal.timeout(10000),
      ...(joining
        ? {
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email: email.value.trim() }),
          }
        : {}),
    });
    const result = await response.json();
    if (!response.ok || !result.ok) {
      error.textContent = result.error || 'Please try again.';
      if (response.status === 400) {
        email.setAttribute('aria-invalid', 'true');
        email.focus();
      }
      return;
    }
    renderWishlist(joining, !joining);
    if (wishlist.open) (joining ? $('#done') : email).focus();
  } catch {
    error.textContent = 'Couldn’t reach the wishlist. Check your connection and try again.';
  } finally {
    pending = false;
    submit.disabled = remove.disabled = false;
    submit.querySelector('span').textContent = 'Join the wishlist';
  }
}
form.onsubmit = (event) => {
  event.preventDefault();
  if (!email.validity.valid || !email.value.split('@')[1]?.includes('.')) {
    email.setAttribute('aria-invalid', 'true');
    error.textContent = 'Enter a valid email address.';
    email.focus();
  } else changeSignup('POST');
};
remove.onclick = () => changeSignup('DELETE');
async function readSignup() {
  if (pending || wishlist.open) return;
  try {
    const response = await fetch('/api/wishlist', { signal: AbortSignal.timeout(5000) });
    if (!response.ok) return;
    const result = await response.json();
    if (!pending && !wishlist.open) renderWishlist(result.saved);
  } catch {
    // The page and form remain usable during a transient status check failure.
  }
}
readSignup();
window.addEventListener('pageshow', (e) => {
  if (e.persisted) readSignup();
});
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) readSignup();
});
