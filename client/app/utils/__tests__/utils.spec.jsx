// @flow
import { fetchWrapper } from 'utils/fetchWrapper';
import React from 'react';
import { renderToStaticMarkup } from 'react-dom/server';
import { Utils } from '../index';

describe('Utils', () => {
  describe('randomString', () => {
    it('should return a string with only lowercase alphanumeric characters', () => {
      const str = Utils.randomString();
      expect(str).toMatch(/^[a-z0-9]+$/);
    });

    it('should produce a non-empty string', () => {
      const str = Utils.randomString();
      expect(str.length).toBeGreaterThan(0);
    });

    it('should produce different outputs over multiple invocations', () => {
      const outputs = new Set();
      for (let i = 0; i < 10; i += 1) {
        outputs.add(Utils.randomString());
      }
      expect(outputs.size).toBe(10);
    });
  });

  describe('setCsrfToken', () => {
    beforeEach(() => {
      document.head.innerHTML = '';
      fetchWrapper.defaults.headers.common['X-CSRF-Token'] = undefined;
    });

    it('should not set anything if meta tag is missing', () => {
      Utils.setCsrfToken();
      expect(
        fetchWrapper.defaults.headers.common['X-CSRF-Token'],
      ).toBeUndefined();
    });

    it('should set token if meta tag is present', () => {
      const meta = document.createElement('meta');
      meta.name = 'csrf-token';
      meta.setAttribute('content', 'secure-token');
      document.head.appendChild(meta);

      Utils.setCsrfToken();
      expect(fetchWrapper.defaults.headers.common['X-CSRF-Token']).toBe(
        'secure-token',
      );
    });

    it('should overwrite an existing CSRF token if re-run', () => {
      const meta = document.createElement('meta');
      meta.name = 'csrf-token';
      meta.setAttribute('content', 'first-token');
      document.head.appendChild(meta);

      Utils.setCsrfToken();
      expect(fetchWrapper.defaults.headers.common['X-CSRF-Token']).toBe(
        'first-token',
      );

      meta.setAttribute('content', 'updated-token');
      Utils.setCsrfToken();
      expect(fetchWrapper.defaults.headers.common['X-CSRF-Token']).toBe(
        'updated-token',
      );
    });
  });

  describe('getPusher', () => {
    beforeEach(() => {
      document.head.innerHTML = '';
    });

    it('should return null if window.Pusher is undefined', () => {
      delete window.Pusher;
      expect(Utils.getPusher()).toBeNull();
    });

    it('should return null if required meta tags are missing', () => {
      window.Pusher = jest.fn();
      expect(Utils.getPusher()).toBeNull();
    });

    const addMeta = (name, content) => {
      const meta = document.createElement('meta');
      meta.setAttribute('name', name);
      meta.setAttribute('content', content);
      document.head.appendChild(meta);
    };

    // A fresh copy of the module, so no earlier Pusher instance is reused
    const freshGetPusher = () => {
      let getPusher;
      jest.isolateModules(() => {
        ({ getPusher } = jest.requireActual('../index').Utils);
      });
      window.Pusher = jest.fn(function Pusher(key, options) {
        Object.assign(this, { key, ...options });
      });
      addMeta('pusher-key', 'abc123');
      addMeta('pusher-cluster', 'mt1');
      return getPusher;
    };

    it('should return a configured Pusher instance with meta tag values', () => {
      const pusher = freshGetPusher()();
      expect(pusher.key).toBe('abc123');
      expect(pusher.cluster).toBe('mt1');
      expect(pusher.auth).toBeUndefined();
    });

    it('should send the CSRF token when authorizing channels', () => {
      const getPusher = freshGetPusher();
      addMeta('csrf-token', 'token123');
      expect(getPusher().auth).toEqual({
        headers: { 'X-CSRF-Token': 'token123' },
      });
    });

    it('should reuse the same connection', () => {
      const getPusher = freshGetPusher();
      expect(getPusher()).toBe(getPusher());
      expect(window.Pusher).toHaveBeenCalledTimes(1);
    });
  });

  describe('renderContent', () => {
    it('should sanitize malicious HTML and preserve safe HTML', () => {
      const malicious = '<img src=x onerror=alert(1) /><p>Hello</p>';
      const result = Utils.renderContent(malicious);
      const html = renderToStaticMarkup(result);
      expect(html).not.toContain('onerror');
      expect(html).toContain('<img src="x"/>');
      expect(html).toContain('<p>Hello</p>');
    });

    it('should return cloned React element with merged props', () => {
      const element = (
        <button className="primary" type="button">
          Click
        </button>
      );
      const result = Utils.renderContent(element, {
        id: 'submitBtn',
        disabled: true,
      });

      expect(React.isValidElement(result)).toBe(true);
      expect(result.type).toBe('button');
      expect(result.props.className).toBe('primary');
      expect(result.props.id).toBe('submitBtn');
      expect(result.props.disabled).toBe(true);
    });

    it('should override props when duplicate keys exist', () => {
      const element = <input type="text" value="default" />;
      const result = Utils.renderContent(element, { value: 'override' });
      expect(result.props.value).toBe('override');
    });

    it('should return non-string non-React values unchanged', () => {
      const obj = { foo: 'bar' };
      expect(Utils.renderContent(obj)).toEqual(obj);
    });

    it('should return null safely', () => {
      expect(Utils.renderContent(null)).toBeNull();
    });

    it('should handle undefined input gracefully', () => {
      expect(Utils.renderContent(undefined)).toBeUndefined();
    });

    it('should preserve fragments', () => {
      const fragmentValue = ['One', 'Two'];
      const fragment = (
        <>
          {fragmentValue.map((txt) => (
            <span key={txt}>{txt}</span>
          ))}
        </>
      );
      const result = Utils.renderContent(fragment, { 'data-test': 'fragment' });

      // Fragments can't be cloned with props directly, but test still returns the same JSX
      expect(React.isValidElement(result)).toBe(true);
    });
  });
});
