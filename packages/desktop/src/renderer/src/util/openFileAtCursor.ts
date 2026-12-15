import bus from '../bus'
import { useEditorStore } from '@/store/editor'

/** Zero-based line/column positions, as Muya and CodeMirror cursors use them. */
export interface CursorRange {
  isCollapsed: boolean
  anchor: { line: number; ch: number }
  focus: { line: number; ch: number }
}

/**
 * Opens `filePath` (or switches to its tab) and places the cursor at `cursor`.
 * An already-active tab is re-rendered so the cursor jump happens immediately.
 */
export const openFileAtCursor = (filePath: string, cursor: CursorRange): void => {
  const editorStore = useEditorStore()
  const openedTab = editorStore.tabs.find((file) =>
    window.fileUtils.isSamePathSync(file.pathname, filePath)
  )
  if (!openedTab) {
    window.electron.ipcRenderer.send('mt::open-file', filePath, { cursor })
    return
  }
  openedTab.cursor = cursor
  if (editorStore.currentFile !== openedTab) {
    editorStore.UPDATE_CURRENT_FILE(openedTab)
    return
  }
  const { id, markdown, history } = openedTab
  bus.emit('file-changed', { id, markdown, cursor, renderCursor: true, history })
}
