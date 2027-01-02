// @flow
import React, { useState, useEffect, useRef } from 'react';
import type { Node } from 'react';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import { faCaretUp } from '@fortawesome/free-solid-svg-icons/faCaretUp';
import { faCaretDown } from '@fortawesome/free-solid-svg-icons/faCaretDown';
import { InputCheckbox } from 'components/Input/InputCheckbox';
import css from './InputMultiSelect.scss';
import type { Checkbox } from './utils';

export type Props = {
  id: string,
  label?: string,
  checkboxes: Checkbox[],
};

export function InputMultiSelect({ id, checkboxes, label }: Props): Node {
  const [opened, setOpened] = useState<boolean>(false);
  const [checkedIds, setCheckedIds] = useState<string[]>(() => checkboxes
    .filter((checkbox) => checkbox.checked)
    .map((checkbox) => checkbox.id));
  const ref = useRef(null);
  const buttonRef = useRef(null);
  const panelId = `${id}-options`;

  const handleOnClick = () => {
    setOpened(!opened);
  };

  const handleChange = ({ checked, id: checkboxId }: Object) => {
    setCheckedIds((ids) => (checked
      ? [...ids, checkboxId]
      : ids.filter((item) => item !== checkboxId)));
  };

  const handleKeyDown = (event: SyntheticKeyboardEvent<HTMLDivElement>) => {
    if (!opened) return;
    if (event.key === 'Escape') {
      event.preventDefault();
      setOpened(false);
      buttonRef.current?.focus();
    } else if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      const boxes = Array.from(
        event.currentTarget.querySelectorAll('input[type="checkbox"]'),
      );
      const current = boxes.indexOf(document.activeElement);
      const down = event.key === 'ArrowDown';
      // wraps around; from the button, Up starts at the last option
      let next = down ? current + 1 : current - 1;
      if (current === -1 && !down) next = boxes.length - 1;
      boxes[(next + boxes.length) % boxes.length].focus();
    }
  };

  // close when keyboard focus moves elsewhere; clicks outside are handled below
  const handleBlur = (event: any) => {
    const next = event.relatedTarget;
    if (next && !event.currentTarget.contains(next)) {
      setOpened(false);
    }
  };

  useEffect(() => {
    const handleClickOutside = (event: any) => {
      if (ref.current && !ref.current.contains(event.target)) {
        setOpened(false);
      }
    };

    document.addEventListener('mousedown', handleClickOutside);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
    };
  }, [ref]);

  if (!checkboxes.length) return null;

  return (
    // eslint-disable-next-line jsx-a11y/no-static-element-interactions
    <div ref={ref} onKeyDown={handleKeyDown} onBlur={handleBlur}>
      <button
        className={`${css.buttonDarkL} ${css.multiSelectButton}`}
        type="button"
        onClick={handleOnClick}
        id={id}
        ref={buttonRef}
        aria-expanded={opened}
        aria-controls={panelId}
      >
        <div>
          {label}
          {checkedIds.length > 0 && ` (${checkedIds.length})`}
        </div>
        <div>
          <FontAwesomeIcon icon={opened ? faCaretUp : faCaretDown} />
        </div>
      </button>
      <div
        id={panelId}
        data-testid="multiSelectCheckboxes"
        aria-labelledby={id}
        className={css.multiSelectCheckboxesWrapper}
        role="group"
        style={{ display: opened ? 'block' : 'none' }}
      >
        <div className={css.multiSelectCheckboxes}>
          {checkboxes.map((checkbox) => (
            <InputCheckbox
              id={checkbox.id}
              name={checkbox.name}
              key={checkbox.id}
              value={checkbox.value}
              checked={checkbox.checked}
              uncheckedValue={checkbox.uncheckedValue}
              label={checkbox.label}
              onChange={handleChange}
            />
          ))}
        </div>
      </div>
    </div>
  );
}
