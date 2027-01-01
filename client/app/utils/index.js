// @flow
import { fetchWrapper } from 'utils/fetchWrapper';
import DOMPurify from 'dompurify';
import React from 'react';
import parse from 'html-react-parser';

const randomString = (): string => Math.random()
  .toString(36)
  .substring(2, 15)
  + Math.random()
    .toString(36)
    .substring(2, 15);

const getCsrfToken = (): ?string => document
  .querySelector('meta[name=csrf-token]')
  ?.getAttribute('content');

const setCsrfToken = (): void => {
  const csrfToken = getCsrfToken();
  if (csrfToken) {
    fetchWrapper.defaults.headers.common['X-CSRF-Token'] = csrfToken;
  }
};

// Shared so that re-rendering doesn't open another connection
let pusherInstance: ?Object = null;

const getPusher = (): Object | null => {
  const { Pusher } = window;
  if (!Pusher) return null;

  const metaPusherKey = document.querySelector('meta[name=pusher-key]');
  const metaPusherCluster = document.querySelector('meta[name=pusher-cluster]');

  if (!metaPusherKey || !metaPusherCluster) return null;

  if (pusherInstance) return pusherInstance;

  const options: Object = {
    cluster: metaPusherCluster.getAttribute('content'),
  };

  // Rails rejects the channel auth request without the CSRF token
  const csrfToken = getCsrfToken();
  if (csrfToken) {
    options.auth = { headers: { 'X-CSRF-Token': csrfToken } };
  }

  pusherInstance = new Pusher(metaPusherKey.getAttribute('content'), options);
  return pusherInstance;
};

const renderContent = (content: string | any, attributes: Object = {}): any => {
  if (typeof content === 'string') {
    return parse(DOMPurify.sanitize(content, { ADD_ATTR: ['target'] }));
  }
  if (React.isValidElement(content)) {
    return React.cloneElement(content, attributes);
  }
  return content;
};

export const Utils = {
  randomString,
  setCsrfToken,
  getPusher,
  renderContent,
};
