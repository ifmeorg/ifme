// @flow
import React, { useEffect, useState } from 'react';
import type { Node } from 'react';
import { I18n } from 'libs/i18n';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import { faTimes } from '@fortawesome/free-solid-svg-icons/faTimes';
import css from './Toast.scss';

type Props = {
  alert?: string,
  notice?: string,
  appendDashboardClass?: boolean,
  autosaveClearKey?: string,
};
export type State = {
  showToast: boolean,
};

export const Toast = ({
  alert, notice, appendDashboardClass, autosaveClearKey,
}: Props): Node => {
  const [showAlert, setShowAlert] = useState<boolean>(
    alert != null
      && alert !== ''
      && !document.documentElement?.hasAttribute('data-turbolinks-preview'),
  );
  const [showNotice, setShowNotice] = useState<boolean>(
    notice != null
      && notice !== ''
      && !document.documentElement?.hasAttribute('data-turbolinks-preview'),
  );
  const hideNotice = () => {
    setShowNotice(false);
  };
  const hideAlert = () => {
    setShowAlert(false);
  };

  useEffect(() => {
    let timer;
    if (showAlert || showNotice) {
      timer = setTimeout(() => {
        hideNotice();
        hideAlert();
      }, 7000);
    }
    return () => {
      clearTimeout(timer);
    };
  }, [showAlert, showNotice]);

  // The server sets this (via flash) only once a create/update actually
  // succeeds, confirming it's safe to drop the matching autosave draft
  // (see components/Form's useAutoSave): a plain form post gives no
  // earlier client-side signal that the save went through.
  useEffect(() => {
    if (!autosaveClearKey) return;
    try {
      localStorage.removeItem(autosaveClearKey);
    } catch {
      // Ignore storage access errors silently
    }
  }, [autosaveClearKey]);

  return (
    <>
      <div
        id="toast-notice"
        aria-label={showNotice ? I18n.t('alert_auto_hide') : ''}
        role="region"
        aria-live="polite"
        aria-atomic="true"
        className={`${
          showNotice ? 'notice toastElementVisible' : 'toastElementHidden'
        } ${css.toast} ${
          showNotice ? 'smallMarginTop' : ''
        } ${
          showNotice && (showAlert || appendDashboardClass)
            ? 'smallMarginBottom'
            : ''
        }`}
      >
        {showNotice && (
          <>
            <div>{notice}</div>
            <button
              id="btn-close-toast-notice"
              type="button"
              onClick={hideNotice}
              aria-label={I18n.t('close')}
            >
              <span aria-hidden="true">
                <FontAwesomeIcon icon={faTimes} />
              </span>
            </button>
          </>
        )}
      </div>
      <div
        id="toast-alert"
        aria-label={showAlert ? I18n.t('alert_auto_hide') : ''}
        role="alert"
        className={`${
          showAlert ? 'alert toastElementVisible' : 'toastElementHidden'
        } ${css.toast} ${
          showAlert && !showNotice ? 'smallMarginTop' : ''
        } ${
          showAlert && appendDashboardClass ? 'smallMarginBottom' : ''
        }`}
      >
        {showAlert && (
          <>
            <div>{alert}</div>
            <button
              id="btn-close-toast-alert"
              type="button"
              onClick={hideAlert}
              aria-label={I18n.t('close')}
            >
              <span aria-hidden="true">
                <FontAwesomeIcon icon={faTimes} />
              </span>
            </button>
          </>
        )}
      </div>
    </>
  );
};

export default ({
  alert, notice, appendDashboardClass, autosaveClearKey,
}: Props): Node => (
  <Toast
    alert={alert}
    notice={notice}
    appendDashboardClass={appendDashboardClass}
    autosaveClearKey={autosaveClearKey}
  />
);
