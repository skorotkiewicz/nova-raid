// The same score/wave lines as the native scores.txt, scoped to this origin.
addToLibrary({
  read_scores__deps: ['$stringToUTF8'],
  read_scores: (dst, capacity) => {
    try {
      const scores = localStorage.getItem('nova-raid.scores') || '';
      return stringToUTF8(scores, dst, capacity);
    } catch (error) {
      console.warn('Nova Raid: cannot load scores', error);
      return 0;
    }
  },
  write_scores__deps: ['$UTF8ToString'],
  write_scores: (src, count) => {
    try {
      localStorage.setItem('nova-raid.scores', UTF8ToString(src, count));
      return 1;
    } catch (error) {
      console.warn('Nova Raid: cannot save scores', error);
      return 0;
    }
  },
});
