// Modelos 3D sencillos (Three.js) de los aditamentos que se reparten sobre la
// pizza. Cada función recibe THREE y un generador de azar, y devuelve un grupo
// centrado en el origen (tamaño aprox. 0.10 del radio de la pizza).
window.PIZZA3D_ADITAMENTOS = (function () {
  "use strict";

  // Material mate con color plano, como el resto del visor.
  function mate(THREE, color, rugosidad) {
    return new THREE.MeshStandardMaterial({
      color: color,
      roughness: rugosidad === undefined ? 0.85 : rugosidad,
      metalness: 0.0
    });
  }

  // Agrega una malla al grupo con posición, escala y giro en Y.
  function sumar(g, THREE, geo, color, x, y, z, escala, giroY) {
    var m = new THREE.Mesh(geo, mate(THREE, color));
    m.position.set(x, y, z);
    if (escala) m.scale.set(escala[0], escala[1], escala[2]);
    m.rotation.y = giroY || 0;
    g.add(m);
    return m;
  }

  // Carne de res: dos trozos irregulares marrones.
  function carne(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.IcosahedronGeometry(0.052, 0);
    for (var i = 0; i < 2; i++) {
      var s = 0.8 + rnd() * 0.5;
      sumar(g, THREE, geo, i ? "#6b3a22" : "#7c4728",
        (rnd() - 0.5) * 0.06, 0.022 * s, (rnd() - 0.5) * 0.06,
        [s, 0.55 * s, s * 0.85], rnd() * 6.28);
    }
    return g;
  }

  // Choclo: granos amarillos amontonados.
  function choclo(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.SphereGeometry(0.017, 8, 6);
    for (var i = 0; i < 7; i++) {
      var a = rnd() * 6.28, r = rnd() * 0.045;
      sumar(g, THREE, geo, i % 2 ? "#e8c23a" : "#f0cf4e",
        Math.cos(a) * r, 0.015, Math.sin(a) * r, [1, 0.85, 1], 0);
    }
    return g;
  }

  // Queso extra: trozos pálidos derretidos.
  function queso(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.BoxGeometry(0.055, 0.012, 0.04);
    for (var i = 0; i < 3; i++) {
      sumar(g, THREE, geo, i % 2 ? "#f2d675" : "#e9c85e",
        (rnd() - 0.5) * 0.06, 0.012, (rnd() - 0.5) * 0.06,
        [0.9 + rnd() * 0.4, 1, 0.8 + rnd() * 0.5], rnd() * 6.28);
    }
    return g;
  }

  // Pepperoni: dos rodajas rojizas y planas.
  function pepperoni(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.CylinderGeometry(0.052, 0.052, 0.012, 14);
    for (var i = 0; i < 2; i++) {
      sumar(g, THREE, geo, i ? "#a8342a" : "#b8402f",
        (rnd() - 0.5) * 0.07, 0.016 + i * 0.006, (rnd() - 0.5) * 0.07,
        [1, 1, 1], rnd() * 6.28);
    }
    return g;
  }

  // Aceitunas: dos aros oscuros.
  function aceitunas(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.TorusGeometry(0.034, 0.012, 6, 14);
    for (var i = 0; i < 2; i++) {
      var m = sumar(g, THREE, geo, "#2d2830",
        (rnd() - 0.5) * 0.06, 0.012, (rnd() - 0.5) * 0.06, [1, 1, 1], rnd() * 6.28);
      m.rotation.x = Math.PI / 2;
    }
    return g;
  }

  // Cebolla: dos arcos blancos finos.
  function cebolla(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.TorusGeometry(0.045, 0.008, 5, 12, Math.PI * 1.2);
    for (var i = 0; i < 2; i++) {
      var m = sumar(g, THREE, geo, i ? "#f2ede2" : "#e6dfd0",
        (rnd() - 0.5) * 0.05, 0.012, (rnd() - 0.5) * 0.05, [1, 1, 1], rnd() * 6.28);
      m.rotation.x = Math.PI / 2;
    }
    return g;
  }

  // Tocino: dos tiras rojizas delgadas.
  function tocino(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.BoxGeometry(0.085, 0.012, 0.028);
    for (var i = 0; i < 2; i++) {
      sumar(g, THREE, geo, i ? "#8a3f2a" : "#a24d31",
        (rnd() - 0.5) * 0.05, 0.012 + i * 0.004, (rnd() - 0.5) * 0.05,
        [1, 1, 1], rnd() * 6.28);
    }
    return g;
  }

  // Pimentón: tres tiras verdes y rojas.
  function pimenton(THREE, rnd) {
    var g = new THREE.Group();
    var geo = new THREE.BoxGeometry(0.07, 0.01, 0.025);
    for (var i = 0; i < 3; i++) {
      sumar(g, THREE, geo, i === 1 ? "#3f8f4a" : "#c0392b",
        (rnd() - 0.5) * 0.06, 0.012, (rnd() - 0.5) * 0.06,
        [1, 1, 1], rnd() * 6.28);
    }
    return g;
  }

  return {
    carne: carne,
    choclo: choclo,
    queso: queso,
    pepperoni: pepperoni,
    aceitunas: aceitunas,
    cebolla: cebolla,
    tocino: tocino,
    pimenton: pimenton
  };
})();
