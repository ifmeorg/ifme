/* eslint-disable react/jsx-props-no-spreading */
// @flow
import React, {
  useState, useRef, type Node, useEffect, useLayoutEffect,
} from 'react';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import { faTimes } from '@fortawesome/free-solid-svg-icons/faTimes';
import { I18n } from 'libs/i18n';
import { Utils } from 'utils';
import { Avatar } from 'components/Avatar';
import { useFocusTrap } from '../../hooks';
import css from './Modal.scss';

type CustomElement = {
  component: string,
  props: Object,
};

export type Props = {
  element?: any,
  elementId?: string,
  body?: any,
  title?: string,
  openListener?: Function,
  open?: boolean,
  className?: string,
};

type ModalPropsExtended = Props & {
  modalKey?: string,
};

export type State = {
  open: boolean,
};

export const Modal = (props: Props): Node => {
  const {
    element,
    elementId,
    body,
    title,
    openListener,
    open: openProps,
    className,
  } = props;

  const [open, setOpen] = useState(!!openProps);
  const [isInteractive, setIsInteractive] = useState(
    !!(element && typeof element === 'object' && element.type === 'button'),
  );
  const modalEl = useRef(null);
  const bodyEl = useRef<?HTMLDivElement>(null);
  const pressedBackdrop = useRef(false);
  const [isOverflowing, setIsOverflowing] = useState(false);

  const toggleOpen = () => {
    const documentBody = ((document.body: any): HTMLBodyElement);
    if (!open) {
      documentBody.classList.add('bodyModalOpen');
    } else {
      documentBody.classList.remove('bodyModalOpen');
    }
    if (!open && openListener) {
      openListener();
    }
    setOpen(!open);
  };

  useFocusTrap(modalEl, open);

  // move focus into the dialog, and give it back when the dialog goes away
  useEffect(() => {
    if (!open) return undefined;
    const previous: any = document.activeElement;
    const dialog: any = modalEl.current;
    if (dialog && !dialog.contains(previous)) {
      dialog.focus({ preventScroll: true });
    }
    return () => previous?.focus?.({ preventScroll: true });
  }, [open]);

  useEffect(() => {
    if (!open) return undefined;
    const closeOnEscape = (event: KeyboardEvent) => {
      // an open menu inside the dialog handles its own Escape first
      if (event.key !== 'Escape' || event.defaultPrevented) return;
      toggleOpen();
    };
    document.addEventListener('keydown', closeOnEscape);
    return () => document.removeEventListener('keydown', closeOnEscape);
  });

  // The box fits its content until the body has to scroll, then it takes up
  // most of the screen. It stays that size while open so it can't flicker.
  useLayoutEffect(() => {
    const node = bodyEl.current;
    if (!open || !node) return undefined;
    setIsOverflowing(false);
    const measure = () => {
      if (node.scrollHeight > node.clientHeight) setIsOverflowing(true);
    };
    measure();
    // content can arrive or grow later, e.g. forms and images
    const observer = new MutationObserver(measure);
    observer.observe(node, {
      attributes: true,
      characterData: true,
      childList: true,
      subtree: true,
    });
    node.addEventListener('load', measure, true);
    window.addEventListener('resize', measure);
    return () => {
      observer.disconnect();
      node.removeEventListener('load', measure, true);
      window.removeEventListener('resize', measure);
    };
  }, [open, body]);

  useEffect(
    () => () => {
      const documentBody = ((document.body: any): HTMLBodyElement);
      documentBody.classList.remove('bodyModalOpen');
    },
    [],
  );

  const handleKeyPress = (
    event: SyntheticKeyboardEvent<HTMLDivElement>,
    keyName: string,
  ) => {
    if (event.key !== keyName) return;
    toggleOpen();
  };

  const displayModalHeader = () => (
    <div className={css.modalBoxHeader}>
      {title && (
        <div
          id="modalTitle"
          className={css.modalBoxHeaderTitle}
          aria-label={title}
        >
          {title}
        </div>
      )}
      <div
        className={`modalClose ${css.modalBoxHeaderClose}`}
        onClick={toggleOpen}
        onKeyDown={(event) => handleKeyPress(event, 'Enter')}
        role="button"
        tabIndex={0}
        aria-label={I18n.t('close')}
      >
        <FontAwesomeIcon icon={faTimes} color="#6D0839" />
      </div>
    </div>
  );

  const displayModalBody = () => (
    <div id="modalDesc" className={css.modalBoxBody} ref={bodyEl}>
      {Utils.renderContent(body)}
    </div>
  );

  // close only when the press and the release are both outside the dialog, so
  // that dragging a text selection out of it doesn't
  const handleMouseDown = (event: SyntheticMouseEvent<HTMLDivElement>) => {
    pressedBackdrop.current = event.target === event.currentTarget;
  };

  const handleClick = (event: SyntheticMouseEvent<HTMLDivElement>) => {
    if (pressedBackdrop.current && event.target === event.currentTarget) {
      toggleOpen();
    }
  };

  const displayModalBox = () => (
    // Escape is handled on the document, wherever focus is
    // eslint-disable-next-line jsx-a11y/click-events-have-key-events
    <div
      className={`modalBackdrop ${css.modalBackdrop}`}
      onMouseDown={handleMouseDown}
      onClick={handleClick}
      tabIndex={-1}
      role="button"
    >
      <div
        className={`modal ${css.modalBox} ${
          isOverflowing ? css.modalBoxFull : ''
        }`}
        role="dialog"
        aria-modal="true"
        aria-labelledby={title ? 'modalTitle' : undefined}
        tabIndex={-1}
        aria-describedby="modalDesc"
        ref={modalEl}
      >
        {displayModalHeader()}
        {displayModalBody()}
      </div>
    </div>
  );

  useEffect(() => {
    if (element && element.component) {
      const { props: elementProps } = ((element: any): CustomElement);
      setIsInteractive(!!elementProps.onClick);
    } else if (
      element
      && typeof element === 'object'
      && element.type === 'button'
    ) {
      setIsInteractive(true);
    }
  }, [element]);

  const resolveElement = () => {
    if (element) {
      return (
        <div
          id={elementId}
          className={`modalElement ${css.modalElement} ${className || ''}`}
          role={!isInteractive ? 'button' : undefined}
          tabIndex={!isInteractive ? 0 : undefined}
          onClick={!isInteractive ? toggleOpen : undefined}
          onKeyDown={
            !isInteractive ? (event) => handleKeyPress(event, 'Enter') : undefined
          }
        >
          {element && element.component ? (
            <Avatar
              {...((element: any).props || {})}
              tabIndex={!isInteractive ? 0 : undefined}
              onClick={!isInteractive ? toggleOpen : undefined}
              onKeyDown={
                !isInteractive
                  ? (event: SyntheticKeyboardEvent<HTMLDivElement>) => handleKeyPress(event, 'Enter')
                  : undefined
              }
            />
          ) : (
            Utils.renderContent(
              element,
              typeof element === 'object' && element.type === 'button'
                ? {
                  tabIndex: 0,
                  onClick: toggleOpen,
                  onKeyDown: (
                    event: SyntheticKeyboardEvent<HTMLDivElement>,
                  ) => handleKeyPress(event, 'Enter'),
                }
                : {},
            )
          )}
        </div>
      );
    }
    return null;
  };

  return (
    <>
      {resolveElement()}
      {open ? displayModalBox() : null}
    </>
  );
};

export default ({
  element,
  elementId,
  title,
  openListener,
  open,
  body,
  modalKey,
  className,
}: ModalPropsExtended): Node => (
  <Modal
    element={element}
    elementId={elementId}
    title={title}
    openListener={openListener}
    body={body}
    open={open}
    key={modalKey}
    className={className}
  />
);
