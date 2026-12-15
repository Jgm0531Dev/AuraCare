/**
 * Decisión de la corona por gesto (TS puro, sin UI ni APIs del sistema; el tiempo llega en cada evento).
 * - Gesto: serie de eventos con menos de gapMs entre sí; al pasar gapMs sin eventos, termina.
 * - Los bordes de la lista se toman al EMPEZAR el gesto. Solo se cambia de página si el gesto empezó en el
 *   borde de esa dirección (abajo -> siguiente, arriba -> anterior) y no desplazó la lista antes.
 * - Máximo una página por gesto; tras cambiar, se ignora la corona lockMs. Un gesto que toca el bloqueo
 *   queda consumido entero (no puede cambiar de página al terminar el bloqueo).
 */
export enum CrownDecision {
  /** No hacer nada. */
  Ignore = 0,
  /** Desplazar la lista de la página visible. */
  Scroll = 1,
  Next = 2,
  Previous = 3
}

export class CrownGesture {
  private readonly gapMs: number;
  private readonly lockMs: number;
  private readonly degreesPerPage: number;
  private lastEventAt: number = -Infinity;
  private lockUntil: number = -Infinity;
  private startAtTop: boolean = false;
  private startAtBottom: boolean = false;
  private consumed: boolean = false;
  private scrolled: boolean = false;
  private accumulated: number = 0;

  constructor(gapMs: number, lockMs: number, degreesPerPage: number) {
    this.gapMs = gapMs;
    this.lockMs = lockMs;
    this.degreesPerPage = degreesPerPage;
  }

  /**
   * @param degree positivo = hacia abajo / página siguiente.
   * @param atTop, atBottom bordes actuales de la lista (true y true si la página no tiene lista).
   * @param canPrev, canNext si existe página anterior / siguiente.
   */
  feed(now: number, degree: number, atTop: boolean, atBottom: boolean, canPrev: boolean, canNext: boolean): CrownDecision {
    if (now - this.lastEventAt >= this.gapMs) {
      this.startAtTop = atTop;
      this.startAtBottom = atBottom;
      this.consumed = false;
      this.scrolled = false;
      this.accumulated = 0;
    }
    this.lastEventAt = now;
    if (now < this.lockUntil) {
      this.consumed = true;
      return CrownDecision.Ignore;
    }
    if (this.consumed || degree === 0) {
      return CrownDecision.Ignore;
    }
    const forward: boolean = degree > 0;
    const edgeOk: boolean = forward ? (this.startAtBottom && canNext) : (this.startAtTop && canPrev);
    if (this.scrolled || !edgeOk) {
      this.scrolled = true;
      this.accumulated = 0;
      return CrownDecision.Scroll;
    }
    if ((this.accumulated > 0) !== forward) {
      this.accumulated = 0;
    }
    this.accumulated += degree;
    if (Math.abs(this.accumulated) < this.degreesPerPage) {
      return CrownDecision.Ignore;
    }
    this.consumed = true;
    this.accumulated = 0;
    this.lockUntil = now + this.lockMs;
    return forward ? CrownDecision.Next : CrownDecision.Previous;
  }

  /** Olvida el gesto en curso (p. ej., al cerrar una alerta o volver de otra pantalla). */
  reset(): void {
    this.lastEventAt = -Infinity;
    this.consumed = false;
    this.scrolled = false;
    this.accumulated = 0;
  }
}
