// @flow
import React from 'react';
import type { Node } from 'react';
import css from './InputRadioGroup.scss';
import type { Option } from './utils';

export type Props = {
  name?: string,
  options: Option[],
  value?: any,
  ariaLabel?: string,
};

export function InputRadioGroup({
  name,
  options,
  value: propValue,
  ariaLabel,
}: Props): Node {
  return (
    <div role="radiogroup" aria-label={ariaLabel} className={css.wrapper}>
      {options.map((option: Option) => (
        <div key={option.value} className={css.content}>
          <label className={css.label} htmlFor={option.id}>
            {option.label}
            <input
              type="radio"
              id={option.id}
              name={name}
              value={option.value}
              defaultChecked={String(option.value) === String(propValue)}
            />
          </label>
        </div>
      ))}
    </div>
  );
}
