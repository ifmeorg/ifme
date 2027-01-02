// @flow
import React, { useState, useEffect, useRef } from 'react';
import type { Node } from 'react';
import DOMPurify from 'dompurify';
import ReactDOMServer from 'react-dom/server';
import { init, exec } from 'pell';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import { faImage } from '@fortawesome/free-solid-svg-icons/faImage';
import { faLink } from '@fortawesome/free-solid-svg-icons/faLink';
import css from './InputTextarea.scss';
import inputCss from './Input.scss';

const handleResult = (type: string) => {
  switch (type) {
    case 'link': {
      const url = window.prompt('URL');
      if (url) exec('createLink', url);
      break;
    }
    case 'image': {
      const src = window.prompt('Please provide a link to your image.');
      if (src) exec('insertImage', src);
      break;
    }
    case 'olist':
      exec('insertOrderedList');
      break;
    case 'ulist':
      exec('insertUnorderedList');
      break;
    default:
      exec(type);
      break;
  }
  return false;
};

const action = (type: string) => ({
  name: type,
  result: () => handleResult(type),
});

const actions = [
  action('bold'),
  action('italic'),
  action('underline'),
  action('strikethrough'),
  action('olist'),
  action('ulist'),
  {
    ...action('link'),
    icon: ReactDOMServer.renderToString(<FontAwesomeIcon icon={faLink} />),
  },
  {
    ...action('image'),
    icon: ReactDOMServer.renderToString(<FontAwesomeIcon icon={faImage} />),
  },
];

const classes = {
  button: css.button,
  selected: css.buttonSelected,
  content: `editorContent ${css.content}`,
};

export type Props = {
  id: string,
  name?: string,
  value?: any,
  required?: boolean,
  hasError?: Function,
  myRef?: any,
  dark?: boolean,
  label?: string,
  error?: boolean,
};

type PellEditor = {
  content: HTMLElement,
};

export function InputTextarea(props: Props): Node {
  const {
    id, name, value: propValue, required, hasError, myRef, dark, label, error,
  } = props;
  const [value, setValue] = useState<string>(
    DOMPurify.sanitize(propValue) || '',
  );
  const editorRef = useRef<?HTMLDivElement>(null);
  const editor = useRef<?PellEditor>(null);

  const onChange = (updatedValue: string) => {
    setValue(DOMPurify.sanitize(updatedValue));
  };

  const onBlur = () => {
    if (required && hasError) {
      hasError(!value || value === '<p><br /></p>');
    }
  };

  const onFocus = (e: SyntheticFocusEvent<HTMLElement>) => {
    if (required && hasError) {
      hasError(false);
    }
    // Only forward focus arriving from outside, otherwise the toolbar buttons
    // and Shift+Tab can never leave the text area.
    const fromInside = e.relatedTarget
      && e.currentTarget.contains((e.relatedTarget: any));
    if (e.target === e.currentTarget && !fromInside && editorRef.current) {
      editorRef.current.getElementsByClassName('editorContent')[0].focus();
    }
  };

  const onPaste = (e: SyntheticEvent<HTMLElement>) => {
    e.preventDefault();

    const clipboardData = (e.originalEvent && e.originalEvent.clipboardData) || e.clipboardData;
    const text = clipboardData ? clipboardData.getData('text/plain') : '';

    document.execCommand('insertHTML', false, DOMPurify.sanitize(text));
  };

  useEffect(() => {
    if (editorRef.current) {
      const currentEditorRef = editorRef.current;
      editor.current = init({
        element: currentEditorRef.getElementsByClassName('editor')[0],
        onChange,
        classes,
        actions,
      });
      if (editor.current) {
        editor.current.content.innerHTML = value;
      }
      const toolbarButtons = currentEditorRef.querySelectorAll(
        '.pell-actionbar button',
      );
      toolbarButtons.forEach((btn: HTMLElement) => {
        btn.addEventListener(
          'mousedown',
          (event: SyntheticEvent<HTMLElement>) => event.preventDefault(),
        );
        btn.addEventListener('click', () => {
          if (editor.current) {
            editor.current.content.focus({ preventScroll: true });
          }
        });
      });
      return () => {
        toolbarButtons.forEach((btn: HTMLElement) => {
          btn.removeEventListener(
            'mousedown',
            (event: SyntheticEvent<HTMLElement>) => event.preventDefault(),
          );
          btn.removeEventListener('click', () => {
            if (editor.current) {
              editor.current.content.focus({ preventScroll: true });
            }
          });
        });
      };
    }
    return undefined;
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    const content = editorRef.current?.querySelector('.editorContent');
    if (!content) return;
    if (label) content.setAttribute('aria-label', label);
    content.setAttribute('aria-invalid', String(!!error));
  }, [label, error]);

  return (
    <div
      id={id}
      className={`${inputCss.default} ${dark ? css.dark : ''} ${css.textarea}`}
      onBlur={onBlur}
      onFocus={onFocus}
      onPaste={onPaste}
      tabIndex={0}
      role="textbox"
      aria-label={label}
      aria-invalid={!!error}
      ref={editorRef}
    >
      <div className={`editor ${css.editor}`} />
      <input
        type="hidden"
        value={value}
        name={name}
        required={required}
        ref={myRef}
      />
    </div>
  );
}
