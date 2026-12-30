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

const setCsrfToken = (): void => {
  const tokenDom = document.querySelector('meta[name=csrf-token]');
  if (tokenDom) {
    const csrfToken = tokenDom.getAttribute('content');
    fetchWrapper.defaults.headers.common['X-CSRF-Token'] = csrfToken;
  }
};

const getPusher = (): Object | null => {
  const { Pusher } = window;
  if (!Pusher) return null;

  const metaPusherKey = document.querySelector('meta[name=pusher-key]');
  const metaPusherCluster = document.querySelector('meta[name=pusher-cluster]');

  if (!metaPusherKey || !metaPusherCluster) return null;

  const options: Object = {
    cluster: metaPusherCluster.getAttribute('content'),
  };

  // Rails rejects the channel auth request without the CSRF token
  const tokenDom = document.querySelector('meta[name=csrf-token]');
  if (tokenDom) {
    options.auth = {
      headers: { 'X-CSRF-Token': tokenDom.getAttribute('content') },
    };
  }

  return new Pusher(metaPusherKey.getAttribute('content'), options);
};

const renderContent = (content: string | any, attributes: Object = {}): any => {
  if (typeof content === 'string') {
    return parse(DOMPurify.sanitize(content));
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
