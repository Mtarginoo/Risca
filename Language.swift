import Foundation

enum Language: String, CaseIterable {
    case english = "en", spanish = "es", brazilianPortuguese = "pt-BR"

    static let preference = "interfaceLanguage"
    init(preferences: UserDefaults) {
        self = preferences.string(forKey: Self.preference).flatMap(Self.init(rawValue:)) ?? .english
    }

    var name: String {
        switch self {
        case .english: return "English"
        case .spanish: return "Español"
        case .brazilianPortuguese: return "Português (Brasil)"
        }
    }

    func callAsFunction(_ key: Message) -> String {
        let values = key.translations
        switch self {
        case .english: return values.en
        case .spanish: return values.es
        case .brazilianPortuguese: return values.ptBR
        }
    }
}

enum Message: CaseIterable {
    case region, display, settings, quit, openImage, missingShortcut
    case tips, edit, cut, copy, paste, selectAll
    case tooltip, openSettings, later, allowCapture, permission, captureError
    case annotate, imageError, retryImage, language, shortcuts, intro
    case add, inactive, remove, press, cancel, none
    case help, restore, autosaved, conflict, invalid, busy
    case space, move, pen, line, arrow, box
    case oval, marker, text, cover, color, weight
    case undo, redo, saveAs, copyHint, cancelHint, drag
    case typeHint, coral, orange, yellow, green, blue
    case violet, white, black, stroke, copied, format
    case saved

    var translations: (en: String, es: String, ptBR: String) {
        switch self {
        case .region: return ("Select area", "Seleccionar área", "Selecionar área")
        case .display: return ("Full screen", "Pantalla completa", "Tela inteira")
        case .settings: return ("Settings…", "Ajustes…", "Ajustes…")
        case .quit: return ("Quit Risca", "Salir de Risca", "Encerrar Risca")
        case .openImage: return ("Open image…", "Abrir imagen…", "Abrir imagem…")
        case .missingShortcut: return ("Shortcut unavailable. Open settings", "Atajo no disponible. Abrir ajustes", "Atalho indisponível. Abrir ajustes")
        case .tips: return ("⌘C  Copy     ⌘S  Save     Esc  Cancel", "⌘C  Copiar     ⌘S  Guardar     Esc  Cancelar", "⌘C  Copiar     ⌘S  Salvar     Esc  Cancelar")
        case .edit: return ("Edit", "Edición", "Editar")
        case .cut: return ("Cut", "Cortar", "Recortar")
        case .copy: return ("Copy", "Copiar", "Copiar")
        case .paste: return ("Paste", "Pegar", "Colar")
        case .selectAll: return ("Select all", "Seleccionar todo", "Selecionar tudo")
        case .tooltip: return ("Risca · Capture and annotate", "Risca · Capturar y anotar", "Risca · Capturar e anotar")
        case .openSettings: return ("Open System Settings", "Abrir Ajustes del Sistema", "Abrir Ajustes")
        case .later: return ("Not now", "Ahora no", "Agora não")
        case .allowCapture: return ("Allow screen capture", "Permitir la captura de pantalla", "Permita a captura de tela")
        case .permission: return ("Enable Risca in Privacy & Security → Screen & System Audio Recording. Quit and reopen the app if macOS asks. Risca only captures an image when you request one.", "Activa Risca en Privacidad y seguridad → Grabación de pantalla y audio del sistema. Si macOS lo solicita, cierra la app y vuelve a abrirla. Risca solo captura una imagen cuando se lo pides.", "Em Privacidade e Segurança → Gravação de Tela e Áudio do Sistema, ative o Risca. Se o macOS solicitar, encerre e reabra o app. O Risca só captura uma imagem quando você pede.")
        case .captureError: return ("Couldn’t capture the screen", "No se pudo capturar la pantalla", "Não foi possível capturar a tela")
        case .annotate: return ("Annotate", "Anotar", "Anotar")
        case .imageError: return ("Image unavailable", "Imagen no disponible", "Imagem indisponível")
        case .retryImage: return ("Choose another image file.", "Elige otro archivo de imagen.", "Escolha outro arquivo de imagem.")
        case .language: return ("Language", "Idioma", "Idioma")
        case .shortcuts: return ("Capture shortcuts", "Atajos de captura", "Atalhos de captura")
        case .intro: return ("Add one or more shortcuts for each action. They work even when another app is active.", "Añade uno o varios atajos para cada acción. Funcionan aunque estés usando otra app.", "Adicione quantos atalhos quiser para cada ação. Eles funcionam mesmo com outros apps em primeiro plano.")
        case .add: return ("Add", "Añadir", "Adicionar")
        case .inactive: return ("Unavailable", "No disponible", "Indisponível")
        case .remove: return ("Remove shortcut", "Eliminar atajo", "Remover atalho")
        case .press: return ("Press a key or combination…", "Pulsa una tecla o combinación…", "Pressione uma tecla ou combinação…")
        case .cancel: return ("Cancel", "Cancelar", "Cancelar")
        case .none: return ("No shortcut", "Sin atajo", "Sem atalho")
        case .help: return ("A single key is reserved for Risca across all apps. Try F6 or a combination. Some function keys require Fn. Press Esc to cancel recording.", "Si eliges una sola tecla, Risca la reservará en todas las apps. Prueba F6 o una combinación. Algunas teclas requieren Fn. Pulsa Esc para cancelar.", "Uma tecla sozinha fica reservada ao Risca em todos os apps. Prefira F6 ou uma combinação. Algumas teclas de função exigem Fn. Esc cancela a gravação.")
        case .restore: return ("Add default ⌃⌥4", "Añadir atajo predeterminado ⌃⌥4", "Adicionar padrão ⌃⌥4")
        case .autosaved: return ("Saved automatically", "Guardado automático", "Salvo automaticamente")
        case .conflict: return ("Already assigned to “%@”.", "Ya está asignado a «%@».", "Já cadastrado em “%@”.")
        case .invalid: return ("Key unavailable. Try another key.", "Tecla no disponible. Prueba otra.", "Tecla indisponível. Tente outra.")
        case .busy: return ("The system rejected this key. Try a different shortcut.", "El sistema rechazó la tecla. Prueba otro atajo.", "O sistema não liberou essa tecla. Tente outro atalho.")
        case .space: return ("Space", "Espacio", "Espaço")
        case .move: return ("Move selection", "Mover selección", "Mover recorte")
        case .pen: return ("Freehand", "Dibujo libre", "Mão livre")
        case .line: return ("Line", "Línea", "Linha")
        case .arrow: return ("Arrow", "Flecha", "Seta")
        case .box: return ("Rectangle", "Rectángulo", "Retângulo")
        case .oval: return ("Ellipse", "Elipse", "Elipse")
        case .marker: return ("Highlighter", "Resaltador", "Marca-texto")
        case .text: return ("Text", "Texto", "Texto")
        case .cover: return ("Cover with black", "Cubrir con negro", "Cobrir com preto")
        case .color: return ("Color", "Color", "Cor")
        case .weight: return ("Line width and text size", "Grosor de línea y tamaño del texto", "Espessura e tamanho do texto")
        case .undo: return ("Undo (⌘Z)", "Deshacer (⌘Z)", "Desfazer (⌘Z)")
        case .redo: return ("Redo (⇧⌘Z)", "Rehacer (⇧⌘Z)", "Refazer (⇧⌘Z)")
        case .saveAs: return ("Save as… (⌘S)", "Guardar como… (⌘S)", "Salvar como… (⌘S)")
        case .copyHint: return ("Copy (⌘C or Return)", "Copiar (⌘C o Intro)", "Copiar (⌘C ou Enter)")
        case .cancelHint: return ("Cancel (Esc)", "Cancelar (Esc)", "Cancelar (Esc)")
        case .drag: return ("Drag to select   ·   ⌘A Full screen   ·   Esc Cancel", "Arrastra para seleccionar   ·   ⌘A Pantalla completa   ·   Esc Cancelar", "Arraste para selecionar   ·   ⌘A Tela inteira   ·   Esc Cancelar")
        case .typeHint: return ("Type and press Return", "Escribe y pulsa Intro", "Digite e pressione Enter")
        case .coral: return ("Coral", "Coral", "Coral")
        case .orange: return ("Orange", "Naranja", "Laranja")
        case .yellow: return ("Yellow", "Amarillo", "Amarelo")
        case .green: return ("Green", "Verde", "Verde")
        case .blue: return ("Blue", "Azul", "Azul")
        case .violet: return ("Violet", "Violeta", "Violeta")
        case .white: return ("White", "Blanco", "Branco")
        case .black: return ("Black", "Negro", "Preto")
        case .stroke: return ("Stroke", "Trazo", "Traço")
        case .copied: return ("Image copied", "Imagen copiada", "Imagem copiada")
        case .format: return ("Format", "Formato", "Formato")
        case .saved: return ("Image saved", "Imagen guardada", "Imagem salva")
        }
    }
}
