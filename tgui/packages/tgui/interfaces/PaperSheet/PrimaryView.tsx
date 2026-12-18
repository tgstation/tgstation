import { Component, createRef, type RefObject } from 'react';
import { Box, Button, Flex, Section, TextArea } from 'tgui-core/components';

import { useBackend, useLocalState } from '../../backend';
import { TEXTAREA_INPUT_HEIGHT } from './constants';
import { PreviewView } from './Preview';
import { PaperSheetStamper } from './Stamper';
import { InteractionType, type PaperContext, type PaperInput } from './types';

// Overarching component that holds the primary view for papercode.
export class PrimaryView extends Component {
  // Reference that gets passed to the <Section> holding the main preview.
  // Eventually gets filled with a reference to the section's scroll bar
  // funtionality.
  scrollableRef: RefObject<HTMLDivElement | null>;

  // The last recorded distance the scrollbar was from the bottom.
  // Used to implement "text scrolls up instead of down" behaviour.
  lastDistanceFromBottom: number;

  // Event handler for the onscroll event. Also gets passed to the <Section>
  // holding the main preview. Updates lastDistanceFromBottom.
  onScrollHandler: (this: GlobalEventHandlers, ev: Event) => any;

  constructor(props) {
    super(props);
    this.scrollableRef = createRef();
    this.lastDistanceFromBottom = 0;

    this.onScrollHandler = (ev) => {
      const scrollable = ev.currentTarget as HTMLDivElement;
      if (scrollable) {
        this.lastDistanceFromBottom =
          scrollable.scrollHeight - scrollable.scrollTop;
      }
    };
  }

  render() {
    const { act, data } = useBackend<PaperContext>();
    const {
      raw_text_input,
      raw_field_input,
      default_pen_font,
      default_pen_color,
      paper_color,
      held_item_details,
      max_length,
      multiline_fields_count,
    } = data;

    const useFont = held_item_details?.font || default_pen_font;
    const useColor = held_item_details?.color || default_pen_color;
    const useBold = held_item_details?.use_bold || false;

    const [inputFieldData, setInputFieldData] = useLocalState(
      'inputFieldData',
      {},
    );

    const [multilineFieldData, setMultilineFieldData] = useLocalState(
      'multilineFieldData',
      {} as Record<string, string>,
    );

    const [textAreaText, setTextAreaText] = useLocalState('textAreaText', '');

    const interactMode =
      held_item_details?.interaction_mode || InteractionType.reading;

    const savableData =
      textAreaText.length ||
      Object.keys(inputFieldData).length ||
      Object.keys(multilineFieldData).length;

    const dmCharacters =
      raw_text_input?.reduce((lhs: number, rhs: PaperInput) => {
        return lhs + rhs.raw_text.length;
      }, 0) || 0;

    const multilineFieldCharacters =
      Object.values(multilineFieldData).reduce((pv: number, cv: string) => {
        return pv + cv.length;
      }, 0) || 0;

    const usedCharacters =
      dmCharacters + multilineFieldCharacters + textAreaText.length;

    const tooManyCharacters = usedCharacters > max_length;

    const canEdit = interactMode === InteractionType.writing;

    return (
      <>
        <PaperSheetStamper scrollableRef={this.scrollableRef} />
        <Flex direction="column" fillPositionedParent>
          <Flex.Item grow={3} basis={1}>
            <PreviewView
              key={`
                ${raw_field_input?.length || 0}_
                ${raw_text_input?.length || 0}_
                ${multiline_fields_count}
              `}
              scrollableRef={this.scrollableRef}
              handleOnScroll={this.onScrollHandler}
              textArea={textAreaText}
              canEdit={canEdit}
            />
          </Flex.Item>
          {canEdit && (
            <Flex.Item shrink={1} height={`${TEXTAREA_INPUT_HEIGHT}px`}>
              <Section
                title="Insert Text"
                fitted
                fill
                buttons={
                  <>
                    <Box
                      inline
                      pr={'5px'}
                      color={tooManyCharacters ? 'bad' : 'default'}
                    >
                      {`${usedCharacters} / ${max_length}`}
                    </Box>
                    <Button.Confirm
                      disabled={!savableData || tooManyCharacters}
                      color="good"
                      onClick={() => {
                        if (textAreaText.length) {
                          act('add_text', { text: textAreaText });
                          setTextAreaText('');
                        }
                        if (Object.keys(inputFieldData).length) {
                          act('fill_input_field', {
                            field_data: inputFieldData,
                          });
                          setInputFieldData({});
                        }
                        if (Object.keys(multilineFieldData).length) {
                          Object.entries(multilineFieldData).forEach(
                            ([multilineFieldIndex, text]) => {
                              // might be better to add a dedicated act for
                              // this, but that requires too much code reuse
                              act('add_text', {
                                multiline_field_index: multilineFieldIndex,
                                text: text,
                              });
                            },
                          );
                          setMultilineFieldData({});
                        }
                      }}
                    >
                      Save
                    </Button.Confirm>
                  </>
                }
              >
                <TextArea
                  style={{ border: 'none' }}
                  value={textAreaText}
                  textColor={useColor}
                  fontFamily={useFont}
                  bold={useBold}
                  height="100%"
                  fluid
                  backgroundColor={paper_color}
                  onChange={(value) => {
                    setTextAreaText(value);

                    if (this.scrollableRef.current) {
                      const thisDistFromBottom =
                        this.scrollableRef.current.scrollHeight -
                        this.scrollableRef.current.scrollTop;
                      this.scrollableRef.current.scrollTop +=
                        thisDistFromBottom - this.lastDistanceFromBottom;
                    }
                  }}
                />
              </Section>
            </Flex.Item>
          )}
        </Flex>
      </>
    );
  }
}
