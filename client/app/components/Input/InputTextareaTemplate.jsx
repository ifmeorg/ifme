// @flow
import React, { useState, useRef } from 'react';
import type { Node } from 'react';
import { I18n } from 'libs/i18n';
import { InputSelect } from 'components/Input/InputSelect';
import { InputTextarea } from 'components/Input/InputTextarea';
import { Utils } from 'utils';
import globalCss from 'styles/_global.scss';
import type { Option } from './utils';
import { mergeRefs } from './utils';

// TODO (julianguyen): Tests after writing stubs for pell editor

export type Props = {
  id: string,
  name?: string,
  value?: any,
  required?: boolean,
  hasError?: Function,
  dark?: boolean,
  options?: Option[],
  myRef?: any,
  label?: string,
  error?: boolean,
};

export const InputTextareaTemplate = ({
  id,
  name,
  value: valueProp,
  required,
  hasError,
  dark,
  options: optionsProp,
  myRef,
  label,
  error,
}: Props): Node => {
  const selectedOption = optionsProp && optionsProp.find((opt) => opt.selected);
  const [value, setValue] = useState<string | void>(
    valueProp || (selectedOption ? selectedOption.value : undefined),
  );
  const [textareaKey, setTextareaKey] = useState<string>('');
  const textareaRef = useRef<?HTMLInputElement>(null);

  const options: ?(Option[]) = optionsProp && optionsProp.length > 0
    ? ([
      {
        id: 'default',
        label: I18n.t('common.form.template'),
        value: '',
      },
      ...optionsProp,
    ]: Option[])
    : null;

  const onChangeForSelect = (e: SyntheticEvent<HTMLInputElement>) => {
    let updatedTextareaValue = '';
    if (textareaRef.current && textareaRef.current.value) {
      updatedTextareaValue = textareaRef.current.value;

      if (options && options.length > 0) {
        options.forEach((option) => {
          updatedTextareaValue = updatedTextareaValue.replace(option.value, '');
        });
      }
    }
    setValue(
      textareaRef.current
        ? `${updatedTextareaValue}${e.currentTarget.value}`
        : e.currentTarget.value,
    );
    setTextareaKey(Utils.randomString());
  };

  return (
    <>
      {options && options.length > 0 && !valueProp && (
        <div className={globalCss.smallMarginBottom}>
          <InputSelect
            id={`${id}-select`}
            options={options}
            onChange={onChangeForSelect}
            value={selectedOption ? selectedOption.value : undefined}
          />
        </div>
      )}
      <InputTextarea
        key={textareaKey}
        id={id}
        name={name}
        value={options ? options[0].value || value : value}
        required={required}
        hasError={hasError}
        myRef={mergeRefs(textareaRef, myRef)}
        dark={dark}
        label={label}
        error={error}
      />
    </>
  );
};
