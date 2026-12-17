import type { Dispatch, SetStateAction } from 'react';
import { Button, Modal, Section } from 'tgui-core/components';

import { LuaCodeEditor } from './LuaCodeEditor';
import type { LuaEditorModal } from './types';

type ChunkViewModalProps = {
  setModal: Dispatch<SetStateAction<LuaEditorModal>>;
  viewedChunk: string;
  setViewedChunk: Dispatch<SetStateAction<string | undefined>>;
  onLoad?: (chunk: string) => void;
};

export const ChunkViewModal = (props: ChunkViewModalProps) => {
  const { setModal, viewedChunk, setViewedChunk, onLoad } = props;
  return (
    <Modal position="absolute" width="50%" height="80%" top="10%" left="25%">
      <Section
        fill
        title="Chunk"
        buttons={
          <>
            {onLoad && (
              <Button
                icon="file-import"
                onClick={() => {
                  onLoad(viewedChunk);
                  setModal(undefined);
                  setViewedChunk(undefined);
                }}
              >
                Load into Editor
              </Button>
            )}
            <Button
              color="red"
              icon="window-close"
              onClick={() => {
                setModal(undefined);
                setViewedChunk(undefined);
              }}
            >
              Close
            </Button>
          </>
        }
      >
        <LuaCodeEditor value={viewedChunk} readOnly />
      </Section>
    </Modal>
  );
};
