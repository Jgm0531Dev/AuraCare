import { describe, it, expect } from '@ohos/hypium';
import { CrownDecision, CrownGesture } from '../main/ets/util/CrownGesture';

const GAP: number = 250;
const LOCK: number = 600;
const DEG: number = 20;

/** Gesto continuo: count eventos de `degree` cada 16 ms desde t0; devuelve las decisiones. */
function spin(g: CrownGesture, t0: number, count: number, degree: number,
  atTop: boolean, atBottom: boolean, canPrev: boolean, canNext: boolean): CrownDecision[] {
  const out: CrownDecision[] = [];
  for (let i = 0; i < count; i++) {
    out.push(g.feed(t0 + i * 16, degree, atTop, atBottom, canPrev, canNext));
  }
  return out;
}

function pages(list: CrownDecision[]): number {
  return list.filter((d: CrownDecision): boolean => d === CrownDecision.Next || d === CrownDecision.Previous).length;
}

export default function crownGestureTest() {
  describe('CrownGesture', () => {
    it('Monitor: un gesto largo hacia adelante cambia UNA sola página', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      const out: CrownDecision[] = spin(g, 0, 100, 5, true, true, false, true);
      expect(pages(out)).assertEqual(1);
      expect(out.indexOf(CrownDecision.Next)).assertEqual(3);
    });

    it('Monitor: hacia atrás no hace nada (primera página)', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      expect(pages(spin(g, 0, 50, -5, true, true, false, true))).assertEqual(0);
    });

    it('lista en medio: desplaza y no cambia de página aunque llegue al borde', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      const first: CrownDecision[] = spin(g, 0, 10, 5, false, false, true, true);
      // Borde alcanzado durante el mismo gesto (sin pausa de 250 ms).
      const rest: CrownDecision[] = spin(g, 160, 40, 5, false, true, true, true);
      expect(first.every((d: CrownDecision): boolean => d === CrownDecision.Scroll)).assertTrue();
      expect(pages(rest)).assertEqual(0);
    });

    it('lista: un gesto que EMPIEZA en el borde inferior pasa a la siguiente', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      spin(g, 0, 10, 5, false, true, true, true);
      expect(pages(spin(g, 1000, 10, 5, false, true, true, true))).assertEqual(1);
    });

    it('lista: un gesto que empieza arriba vuelve a la anterior; hacia abajo desplaza', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      const down: CrownDecision[] = spin(g, 0, 5, 5, true, false, true, true);
      expect(down[0]).assertEqual(CrownDecision.Scroll);
      const up: CrownDecision[] = spin(g, 1000, 10, -5, true, false, true, true);
      expect(up.indexOf(CrownDecision.Previous) >= 0).assertTrue();
      expect(pages(up)).assertEqual(1);
    });

    it('tras cambiar de página ignora la corona 600 ms, aunque haya pausas', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      expect(pages(spin(g, 0, 4, 5, true, true, true, true))).assertEqual(1);
      // Nuevo gesto a los 300 ms (pausa > 250) pero dentro del bloqueo: queda consumido entero.
      expect(pages(spin(g, 348, 40, 5, true, true, true, true))).assertEqual(0);
      // Gesto nuevo tras el bloqueo: vuelve a funcionar.
      expect(pages(spin(g, 2000, 4, 5, true, true, true, true))).assertEqual(1);
    });

    it('última página: hacia adelante no cambia', 0, () => {
      const g: CrownGesture = new CrownGesture(GAP, LOCK, DEG);
      expect(pages(spin(g, 0, 40, 5, true, true, true, false))).assertEqual(0);
    });
  });
}
