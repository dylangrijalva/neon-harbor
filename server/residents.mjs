// Each resident has a home block, a job and a line about their corner of town.
// Their morning route runs between work and transit. After dusk they head home.
const neighborhoods = [
  [
    ['Luma', 'weaver', 'My aunt tied every red knot on the lantern rope.'],
    ['Pep', 'hawker', 'The good persimmons have a star on the bottom.'],
    ['Aki', 'cook', 'We strain our broth through a silk kite.'],
    ['Nan', 'baker', 'The oven still runs on steam from the old core.'],
    ['Yaro', 'porter', 'The last train always carries one empty basket.'],
    ['Cleo', 'tailor', 'I mend umbrellas with a little moonlight.'],
  ],
  [
    ['Rill', 'welder', 'That blue spark means the gears are in tune.'],
    ['Venn', 'engineer', 'I grew up in the shadow of a piston.'],
    ['Mina', 'mechanic', 'These fans once cooled a whole mountain.'],
    ['Jax', 'inspector', 'Listen for the third tap before crossing.'],
    ['Otta', 'scrapper', 'I will trade you a story for a copper cog.'],
    ['Bram', 'janitor', 'The back elevator wakes up without a key.'],
  ],
  [
    ['Ivo', 'gardener', 'The roofs grow strawberries even in fog.'],
    ['Cora', 'courier', 'My fastest route has exactly forty stairs.'],
    ['Pico', 'champion', 'Try tapping a moment before the lights align.'],
    ['Hana', 'barista', 'The foam tells you how high the wind is.'],
    ['Petal', 'dyer', 'Half the city wears my shade of blue.'],
    ['Niko', 'bellhop', 'Our top floor looks down on the clouds.'],
  ],
  [
    ['Sola', 'fishmonger', 'The eels glow brightest just before sunrise.'],
    ['Koi', 'shipwright', 'We name each boat after a lost street.'],
    ['Anri', 'chef', 'I never cook without a sprig of sea fennel.'],
    ['Bo', 'ferryman', 'We used to row across these tracks.'],
    ['Ada', 'innkeeper', 'Each guest leaves us a shell.'],
    ['Fin', 'diver', 'The power lines go miles beneath the sea.'],
  ],
  [
    ['Noa', 'archivist', 'The river learned this song from the turbines.'],
    ['Wisp', 'cleaner', 'The old city is still down there, humming.'],
    ['Oren', 'conductor', 'I carry a lamp for the forgotten stops.'],
    ['Pia', 'collector', 'Tunnel glass is worth more than gold here.'],
    ['Rune', 'electrician', 'Some lights blink in a code of their own.'],
    ['Buzz', 'painter', 'All our sunsets come from a tin.'],
  ],
  [
    ['Aster', 'librarian', 'Borrow a seed and bring back a flower.'],
    ['Maple', 'ranger', 'Even the clock has grown roots.'],
    ['Iris', 'botanist', 'The leaves always lean toward the buried core.'],
    ['Taro', 'tea maker', 'The kettle whistles along with the finches.'],
    ['Lin', 'beekeeper', 'My bees ride the morning train.'],
    ['Fern', 'scout', 'The smallest door leads to the largest tree.'],
  ],
  [
    ['Yu', 'caretaker', 'The station was a power plant in another life.'],
    ['Milo', 'gamer', 'Try the pulse cabinet in the arcade. Tap F.'],
    ['Tess', 'dispatcher', 'Open your map to catch a train anywhere.'],
    ['Ola', 'noodle cook', 'Share a bowl with a friend before it cools.'],
    ['Lux', 'clerk', 'The shop stocks a special cap for couriers.'],
    ['Roe', 'launderer', 'My dryer turns every lost sock into a star.'],
  ],
  [
    ['Lyra', 'host', 'I count the stars before closing time.'],
    ['Rem', 'baker', 'My bread rises twice as high up here.'],
    ['Zia', 'pilot', 'A paper ticket can float all the way home.'],
    ['Ori', 'radio host', 'The north tower broadcasts our lullabies.'],
    ['Ash', 'technician', 'We give every turbine a name.'],
    ['Echo', 'climber', 'The highest bridge sings in a strong wind.'],
  ],
];

export const residents = neighborhoods.flatMap((block, d) =>
  block.map(([name, job, story], i) => ({
    id: -(d * 6 + i + 1),
    d,
    i,
    name,
    job,
    story,
    look: [
      (i + d) % 6,
      (i * 5 + d) % 6,
      (d * 2 + i) % 6,
      (i + d * 3) % 6,
      (i * 3 + d) % 6,
      (d + i * 2) % 6,
      (i + 1) % 6,
      (d + i + 2) % 6,
      i % 3 ? (i + d) % 6 : 0,
      (i * 4 + d) % 6,
      (i + d * 2) % 6,
    ],
  })),
);

export const resident = (id) => residents[-id - 1];

export function residentPose(person, minutes, weather, tick) {
  const { id, d, i, name, job, look } = person;
  const wet = ['heavy', 'storm', 'rain'].includes(weather) && d !== 4;
  const dark = minutes >= 1200 || minutes < 360;
  const onBreak = minutes >= 720 && minutes < 815;
  const phase = ((minutes + d * 11 + i * 19) % 48) / 48;
  const fraction = Math.min(1, Math.max(0, (Math.abs(2 * phase - 1) - 0.2) / 0.55));
  const moving = fraction > 0 && fraction < 1;
  const home = i * 240 + 120;
  const distance = (i % 2 ? -1 : 1) * (dark ? 64 : onBreak ? 112 : 102);
  const start = wet ? 184 : 193;
  const end = wet ? 219 : onBreak ? 268 : 225 + (i % 3) * 18;
  const dx = moving ? Math.sign(distance) * (phase < 0.5 ? -1 : 1) : 0;
  const dy = moving ? (phase < 0.5 ? -1 : 1) : 0;
  const emote = wet ? 'umbrella' : moving ? '' : onBreak ? 'eat' : dark ? 'phone' : 'interact';
  const chatting = !moving && tick % 450 < 100 && i === Math.floor(tick / 450) % 6;
  return {
    id,
    name,
    job,
    look,
    d,
    inside: -1,
    x: Math.round(home + distance * fraction),
    y: Math.round(start + (end - start) * fraction),
    dx,
    dy,
    dir: dx < 0 ? 180 : dx > 0 ? 0 : 270,
    sprint: false,
    emote,
    chat: chatting ? (wet ? 'Stay dry!' : 'Hello there!') : '',
  };
}

export function host(d, inside, type, tick) {
  const base = residents[d * 6 + inside];
  return {
    id: base.id - 100,
    name: {
      station: 'Rue',
      ramen: 'Juniper',
      shop: 'Bento',
      apartment: 'Nori',
      arcade: 'Patch',
      hotel: 'Dove',
      laundry: 'Lina',
      workshop: 'Cato',
      cafe: 'Pear',
      library: 'Aster',
      greenhouse: 'Zinnia',
      hidden: 'Keeper',
    }[type],
    job: type,
    d,
    inside,
    look: [...base.look.slice(0, 8), 5, 1, 0],
    x: 240 + Math.round(Math.sin(tick / 65) * 22),
    y: 121,
    dx: 0,
    dy: 0,
    dir: 270,
    sprint: false,
    emote: tick % 120 < 28 ? 'interact' : '',
    chat: '',
  };
}
