import { BusinessError } from '@kit.BasicServicesKit';
import { Logger } from './Logger';
import { RELEASE_MODE } from './AppConfig';

/** Trazas de navegación (corona/toque): solo en builds de desarrollo. */
export const NAV_TRACE: boolean = !RELEASE_MODE;

/**
 * Id del desplazable de cada página del ArcSwiper (Monitor 0 ... Ajustes 5). La corona desplaza de
 * forma nativa el componente desplazable que tiene el foco (patrón indicado por Huawei, v1.0.3).
 */
export const CROWN_PAGE_IDS: string[] =
  ['crown_monitor', 'crown_sensores', 'crown_rango', 'crown_ficha', 'crown_contactos', 'crown_ajustes'];
/** Desplazable de la ruta Añadir/Editar contacto. */
export const CROWN_ADD_CONTACT_ID: string = 'crown_add_contact';

export type PageChangedListener = (index: number) => void;

/**
 * Coordinación de las páginas del ArcSwiper (sin estado de UI propio).
 * - Index avisa cada cambio de página; las páginas con scroll vuelven al inicio al dejar de verse.
 * - v1.0.3: ya no hay receptor propio ni reenvío de la corona. Cada página tiene un desplazable enfocable
 *   (CROWN_PAGE_IDS) y aquí se pide el foco para el de la página visible. La corona NUNCA cambia de página:
 *   Index corta su propagación antes de que llegue al ArcSwiper.
 */
class CrownNav {
  private listeners: PageChangedListener[] = [];
  private activePage: number = 0;

  onPageChanged(listener: PageChangedListener): () => void {
    this.listeners.push(listener);
    return (): void => {
      const index: number = this.listeners.indexOf(listener);
      if (index >= 0) {
        this.listeners.splice(index, 1);
      }
    };
  }

  notifyPageChanged(index: number): void {
    this.activePage = index;
    this.listeners.forEach((listener: PageChangedListener): void => {
      try {
        listener(index);
      } catch (err) {
        Logger.error('CrownNav', 'listener de página falló', err as Object);
      }
    });
  }

  /**
   * onAppear de una página: el ArcSwiper construye varias páginas por adelantado, así que solo pide el
   * foco la visible (si no, la última construida se quedaría con la corona).
   */
  focusIfActive(ui: UIContext, page: number, reason: string): void {
    if (page === this.activePage) {
      this.focusPage(ui, page, reason);
    }
  }

  /** Foco al desplazable de la página indicada (siguiente frame). */
  focusPage(ui: UIContext, page: number, reason: string): void {
    if (page < 0 || page >= CROWN_PAGE_IDS.length) {
      return;
    }
    this.requestFocus(ui, CROWN_PAGE_IDS[page], reason);
  }

  /**
   * FocusController.requestFocus(id) (API 12+; focusControl.requestFocus es la API antigua). Lanza 150001
   * (no enfocable), 150002 (ancestro no enfocable) o 150003 (no está en el árbol). Si falla (p. ej.,
   * Contactos sin lista), se limpia el foco para que la corona no desplace una página que no se ve.
   */
  requestFocus(ui: UIContext, id: string, reason: string): void {
    setTimeout((): void => {
      try {
        ui.getFocusController().requestFocus(id);
        if (NAV_TRACE) {
          Logger.info('CrownNav', `[nav] foco -> ${id} (${reason})`);
        }
      } catch (err) {
        const code: number = (err as BusinessError).code;
        Logger.warn('CrownNav', `requestFocus ${id} falló code=${code} (${reason})`);
        try {
          ui.getFocusController().clearFocus();
        } catch (clearErr) {
          Logger.error('CrownNav', 'clearFocus falló', clearErr as Object);
        }
      }
    }, 0);
  }
}

export const crownNav: CrownNav = new CrownNav();
