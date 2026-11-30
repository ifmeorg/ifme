// @flow
import { faCaretDown } from '@fortawesome/free-solid-svg-icons/faCaretDown';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import type { Node } from 'react';
import React, { useState } from 'react';
import { Utils } from 'utils';
import css from './Input.scss';
import type { Option } from './utils';

export type Props = {
  id: string,
  name?: string,
  ariaLabel?: string,
  label?: string,
  value?: any,
  options: Option[],
  onChange?: Function,
  required?: boolean,
  hasError?: (errorPresent: boolean) => void,
  myRef?: any,
};

export function InputSelect({
  id,
  name,
  options,
  ariaLabel,
  label,
  onChange,
  value: propValue,
  required,
  hasError,
  myRef,
}: Props): Node {
  const [value, setValue] = useState<any>(propValue);

  const toggleValue = (e: SyntheticEvent<HTMLInputElement>) => {
    const newValue = e.currentTarget.value;
    if (required && hasError) {
      hasError(!newValue);
    }
    setValue(newValue);
    if (onChange) {
      onChange(e);
    }
  };

  return (
    <div className={css.select}>
      <div className={css.selectIcon} role="presentation">
        <FontAwesomeIcon icon={faCaretDown} />
      </div>
      <select
        id={id}
        name={name}
        aria-label={label || ariaLabel}
        value={value}
        onChange={toggleValue}
        required={required}
        ref={myRef}
      >
        {options.map((option: Option) => (
          <option
            id={option.id}
            value={option.value}
            key={option.value}
            selected={option.selected}
          >
            {Utils.renderContent(option.label)}
          </option>
        ))}
      </select>
    </div>
  );
}
