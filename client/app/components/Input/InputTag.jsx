// @flow
/* eslint-disable react/jsx-props-no-spreading */
import React, { useState, useEffect, useRef } from 'react';
import type { Node } from 'react';
import { useCombobox } from 'downshift';
import { I18n } from 'libs/i18n';
import { InputCheckbox } from 'components/Input/InputCheckbox';
import type { Checkbox } from './utils';
import inputCss from './Input.scss';
import css from './InputTag.scss';

export type Props = {
  id: string,
  name: string,
  placeholder?: string,
  ariaLabel?: string,
  checkboxes: Checkbox[],
  onChange?: Function,
  onCheckboxChange?: Function,
};

export function InputTag({
  id,
  name,
  placeholder,
  ariaLabel,
  checkboxes: defaultCheckboxes,
  onChange,
  onCheckboxChange,
}: Props): Node {
  const [checkboxes, setCheckboxes] = useState<Checkbox[]>(defaultCheckboxes);
  const [previousDefault, setPreviousDefault] = useState<Checkbox[]>(
    defaultCheckboxes,
  );
  const [inputValue, setInputValue] = useState<string>('');
  const accessibleName = ariaLabel || placeholder;
  const containerRef = useRef(null);
  const selectedRef = useRef(null);
  // position of a tag being removed by keyboard
  const removedIndex = useRef<number>(-1);

  // follow the parent when it passes in a new list
  if (defaultCheckboxes !== previousDefault) {
    setPreviousDefault(defaultCheckboxes);
    setCheckboxes(defaultCheckboxes);
  }

  const check = (inputId: string, checked: boolean) => {
    const newCheckboxes = checkboxes.map((checkbox: Checkbox) => {
      const newCheckbox = { ...checkbox };
      if (newCheckbox.id === inputId) {
        newCheckbox.checked = checked;
        if (onCheckboxChange) {
          onCheckboxChange(newCheckbox);
        }
      }
      return newCheckbox;
    });

    setCheckboxes(newCheckboxes);
  };

  // removing a tag unmounts its checkbox, so hand focus to a neighbour
  useEffect(() => {
    const index = removedIndex.current;
    if (index < 0) return;
    removedIndex.current = -1;
    const boxes = selectedRef.current?.querySelectorAll(
      'input[type="checkbox"]',
    );
    const next = boxes?.[index]
      || boxes?.[index - 1]
      || containerRef.current?.querySelector('[role="combobox"]');
    next?.focus();
  }, [checkboxes]);

  const onSelectedKeyDown = (e: SyntheticKeyboardEvent<HTMLDivElement>) => {
    if (e.key !== ' ') return;
    removedIndex.current = Array.from(
      e.currentTarget.querySelectorAll('input[type="checkbox"]'),
    ).indexOf(e.target);
  };

  const checkboxChange = (checkbox: { checked: boolean, id: string }) => {
    const { checked, id: inputId } = checkbox;
    if (
      !checked
      && checkboxes.filter((item: Checkbox) => item.id === inputId && item.checked)
        .length
    ) {
      check(inputId, false);
    }
  };

  const getSuggestions = (label: string): Checkbox[] => {
    const value = label.trim().toLowerCase();
    const unchecked = checkboxes.filter(
      (checkbox: Checkbox) => !checkbox.checked,
    );
    if (value.length === 0) return unchecked;
    return unchecked.filter(
      (checkbox: Checkbox) => checkbox.label.toLowerCase().indexOf(value) > -1,
    );
  };

  const suggestions = getSuggestions(inputValue);

  const {
    isOpen,
    getMenuProps,
    getInputProps,
    getItemProps,
    highlightedIndex,
    openMenu,
  } = useCombobox<Checkbox>({
    items: suggestions,
    inputValue,
    selectedItem: null,
    defaultHighlightedIndex: 0,
    itemToString: (item: ?Checkbox) => (item ? item.label : ''),
    onInputValueChange: ({ inputValue: newInputValue }) => {
      setInputValue(newInputValue || '');
    },
    stateReducer: (state, { type, changes }) => {
      switch (type) {
        case useCombobox.stateChangeTypes.InputKeyDownEnter:
        case useCombobox.stateChangeTypes.ItemClick:
          // keep the menu open and reset the search after a pick
          return {
            ...changes,
            isOpen: true,
            inputValue: '',
            highlightedIndex: 0,
          };
        case useCombobox.stateChangeTypes.InputClick:
          // clicking the input always reveals the options, never toggles them off
          return { ...changes, isOpen: true };
        default:
          return changes;
      }
    },
    onStateChange: ({ type, selectedItem }) => {
      switch (type) {
        case useCombobox.stateChangeTypes.InputKeyDownEnter:
        case useCombobox.stateChangeTypes.ItemClick: {
          // suggestions only hold unchecked items
          if (selectedItem) check(selectedItem.id, true);
          break;
        }
        default:
          break;
      }
    },
  });

  const onInputKeyDown = (e: SyntheticKeyboardEvent<HTMLInputElement>) => {
    // no suggestion to select: surface the typed value (e.g. to create a new tag)
    if (e.key !== 'Enter' || suggestions.length > 0) return;
    const value = inputValue.trim().toLowerCase();
    // already selected (or nothing typed and nothing left): nothing to create
    const nothingNew = value
      ? checkboxes.some((checkbox) => checkbox.label.toLowerCase() === value)
      : checkboxes.length > 0;
    if (nothingNew) {
      e.preventDefault();
    } else if (onChange) {
      e.preventDefault();
      onChange({ label: inputValue, checkboxes });
    }
  };

  const displayCheckbox = (checkbox: Checkbox): Node => {
    if (!checkbox.checked) return null;
    return (
      <InputCheckbox
        id={checkbox.id}
        name={name}
        key={checkbox.id}
        value={checkbox.value}
        label={checkbox.label}
        onChange={checkboxChange}
        checked
      />
    );
  };

  return (
    <div id={id} ref={containerRef}>
      <div className={`tagMenu ${css.tagMenu}`}>
        <input
          {...getInputProps({
            id: `autosuggest-${id}`,
            className: `tagAutocomplete ${inputCss.tagAutocomplete}`,
            placeholder,
            // there's no downshift label element to point to
            'aria-labelledby': undefined,
            'aria-label': accessibleName,
            onFocus: () => {
              if (!isOpen) openMenu();
            },
            onKeyDown: onInputKeyDown,
          })}
        />
        <ul
          {...getMenuProps({
            'aria-labelledby': undefined,
            'aria-label': accessibleName,
          })}
          className={`${css.suggestionsList} ${
            isOpen && suggestions.length ? css.suggestionsContainerOpen : ''
          }`}
        >
          {isOpen
            && suggestions.map((checkbox: Checkbox, index: number) => (
              <li
                className={`${css.suggestion} ${
                  index === highlightedIndex ? css.suggestionHighlighted : ''
                }`}
                key={checkbox.id}
                {...getItemProps({ item: checkbox, index })}
              >
                <div className="tagLabel">{checkbox.label}</div>
              </li>
            ))}
        </ul>
        <div role="status">
          {isOpen && inputValue.trim() && !suggestions.length ? (
            <div className={css.noMatches}>
              {I18n.t('common.form.no_matches')}
            </div>
          ) : null}
        </div>
      </div>
      {/* eslint-disable-next-line jsx-a11y/no-static-element-interactions */}
      <div
        className={css.tagCheckboxes}
        ref={selectedRef}
        onKeyDown={onSelectedKeyDown}
      >
        {checkboxes.map((checkbox: Checkbox) => displayCheckbox(checkbox))}
      </div>
    </div>
  );
}
