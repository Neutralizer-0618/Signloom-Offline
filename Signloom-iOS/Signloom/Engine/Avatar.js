// The lesson already animates fcHead, fcFeatures, fcEyes, both brows and the
// mouth. Switch only the illustration around them, even mid-sign or mid-seek.
;(() => {
  'use strict';
  if (typeof window.signloomAvatar === 'function') return;
  const ns = 'http://www.w3.org/2000/svg';
  function layer(markup) {
    const g = document.createElementNS(ns, 'g');
    g.setAttribute('class', 'fcWoman');
    g.innerHTML = markup;
    return g;
  }
  function install(art) {
    const head = art.querySelector('#fcHead');
    const features = head?.querySelector('#fcFeatures');
    const eyes = features?.querySelector('#fcEyes');
    if (!eyes || features.parentNode !== head || !head.parentNode) return false;
    if (head.querySelector('.fcWoman')) return true;

    // The original garment and hair are the ungrouped paths preceding the head
    // and features. Leave them in place so the default portrait is reversible.
    const style = document.createElement('style');
    style.textContent = `
      #fcArt:not([data-avatar="woman"]) .fcWoman,
      #fcArt[data-avatar="woman"] > g[clip-path] > path,
      #fcArt[data-avatar="woman"] #fcHead > path { display:none }
      #fcArt[data-avatar="woman"] :is(#fcBrowL,#fcBrowR) {stroke:#493334;stroke-width:4.9}
      #fcArt[data-avatar="woman"] #fcMouth {stroke:#963f50;stroke-width:3.45}
    `;
    document.head.appendChild(style);

    // This layer stays still while the signer's head turns.
    head.parentNode.insertBefore(layer(`
      <path d="M14 187Q24 156 53 150L79 141H121L147 150Q176 156 186 187Z" fill="#753F58"/>
      <path d="M40 170Q67 147 100 147T160 170L165 188H35Z" fill="#8B516C"/>
      <path d="M80 117L78 143Q80 152 100 160Q120 152 122 143L120 117Z" fill="#F0AA81"/>
      <path d="M80 122Q100 133 120 122L121 138Q101 152 79 137Z" fill="#C47758"/>
      <path d="M78 141Q84 151 100 159L83 167Q72 160 67 145Z M122 141Q116 151 100 159L117 167Q128 160 133 145Z" fill="#FFE9D0"/>
      <path d="M100 161V177" stroke="#65384E" stroke-width="2"/>
      <circle cx="100" cy="169" r="2.4" fill="#F7CA91"/>
    `), head);

    // The fringe clears the highest animated eyebrows. Keep the hair inside
    // the pointing arrows, including at the extremes of a head shake.
    head.insertBefore(layer(`
      <defs>
        <linearGradient id="fcChestnut" x1="62" y1="22" x2="141" y2="137" gradientUnits="userSpaceOnUse">
          <stop stop-color="#60443E"/><stop offset=".43" stop-color="#423037"/><stop offset="1" stop-color="#2B2530"/>
        </linearGradient>
      </defs>
      <path d="M110 13C74 1 43 24 42 66L41 111C40 133 51 145 75 143L82 126H118L125 143C149 145 161 132 159 108L158 64C157 35 140 12 110 13Z" fill="url(#fcChestnut)"/>
      <path d="M46 87Q45 125 61 134Q49 119 54 91M151 82Q159 119 141 135Q151 116 145 92" fill="#78544A" opacity=".55"/>
      <path d="M57 83C41 75 43 103 60 104M143 83C159 75 157 103 140 104" fill="#E89E77"/>
      <path d="M50 88Q55 86 56 96M150 88Q145 86 144 96" stroke="#B66F57" stroke-width="2.2" stroke-linecap="round"/>
      <path d="M53 70Q52 27 99 26Q148 25 147 70L143 99C141 115 126 127 111 135Q100 141 89 135C74 127 59 115 57 99Z" fill="url(#fcSkin)"/>
      <path d="M54 69Q59 55 73 53C96 50 107 42 116 33Q126 52 139 56L146 71L148 43L108 21L61 34Z" fill="#DC8D65" opacity=".35"/>
      <path d="M56 86C56 70 55 57 69 52C89 46 103 47 116 30C127 49 144 45 144 80L143 92Q157 71 151 46Q144 19 113 18Q61 8 48 50Q43 71 56 86Z" fill="url(#fcChestnut)"/>
      <path d="M55 48Q67 19 101 20M63 45Q83 38 91 32M124 24Q141 30 146 48" stroke="#94685A" stroke-linecap="round" stroke-width="3.3" opacity=".65"/>
      <path d="M50 103a4.3 4.3 0 1 0 8.6 0a4.3 4.3 0 1 0-8.6 0 M141.4 103a4.3 4.3 0 1 0 8.6 0a4.3 4.3 0 1 0-8.6 0" fill="#FFD58B"/>
    `), features);
    eyes.appendChild(layer(`
      <path d="M69 83Q65 85 62 81Q62 86 66 87ZM131 83Q135 85 138 81Q138 86 134 87Z" fill="#493937"/>
    `));
    return true;
  }

  window.signloomAvatar = function (choice) {
    const art = document.getElementById('fcArt');
    if (!art) return 'man';
    if (choice !== undefined) {
      art.dataset.avatar = choice === 'woman' && install(art) ? 'woman' : 'man';
    }
    return art.dataset.avatar === 'woman' ? 'woman' : 'man';
  };
})();
