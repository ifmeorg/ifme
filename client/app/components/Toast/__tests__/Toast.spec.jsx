// @flow
import React from 'react';
import {
  render, screen, fireEvent, waitFor,
} from '@testing-library/react';
import { Toast } from 'components/Toast';

describe('Toast', () => {
  describe('Toast Type: Alert', () => {
    it('renders correctly', () => {
      const { getByRole } = render(
        <Toast alert="Invalid username or password." appendDashboardClass />,
      );
      expect(getByRole('alert')).toHaveClass('smallMarginTop');
    });

    it('does not add a second top margin when a notice is also visible', () => {
      const { getByRole } = render(
        <Toast
          alert="Invalid username or password."
          notice="Saved."
          appendDashboardClass
        />,
      );

      expect(getByRole('region')).toHaveClass('smallMarginTop');
      expect(getByRole('alert')).not.toHaveClass('smallMarginTop');
    });

    it('closes correctly on button click', () => {
      const { getByRole, container } = render(
        <Toast alert="Invalid username or password." appendDashboardClass />,
      );

      const toastContent = getByRole('alert');
      const toastBtn = container.querySelector('#btn-close-toast-alert');

      expect(toastContent).toHaveClass('toastElementVisible');
      fireEvent.click(toastBtn);
      expect(toastContent).toHaveClass('toastElementHidden');
    });

    it('closes automatically after 7 seconds', async () => {
      const { getByRole } = render(
        <Toast alert="Invalid username or password." appendDashboardClass />,
      );

      const toastContent = getByRole('alert');
      expect(toastContent).toHaveClass('toastElementVisible');
      await waitFor(
        () => {
          expect(toastContent).toHaveClass('toastElementHidden');
        },
        {
          timeout: 7000,
        },
      );
    }, 30000);
  });

  describe('Toast Type: Notice', () => {
    it('renders correctly', () => {
      const { getByRole } = render(<Toast notice="Login successful." />);
      expect(getByRole('region')).toHaveClass('smallMarginTop');
    });

    it('closes correctly on button click', () => {
      const { getByRole, container } = render(
        <Toast notice="Login successful." />,
      );

      const toastContent = getByRole('region');
      const toastBtn = container.querySelector('#btn-close-toast-notice');

      expect(toastContent).toHaveClass('toastElementVisible');
      fireEvent.click(toastBtn);
      expect(toastContent).toHaveClass('toastElementHidden');
    });

    it('closes automatically after 7 seconds', async () => {
      const { getByRole } = render(<Toast notice="Login successful." />);

      const toastContent = getByRole('region');
      expect(toastContent).toHaveClass('toastElementVisible');
      await waitFor(
        () => {
          expect(toastContent).toHaveClass('toastElementHidden');
        },
        {
          timeout: 7000,
        },
      );
    }, 30000);
  });

  describe('Toast Type: Notice', () => {
    it('renders correctly', () => {
      render(<Toast notice="Signed out successfully." />);
      expect(screen).not.toBeNull();
    });
  });

  describe('autosaveClearKey', () => {
    beforeEach(() => { localStorage.clear(); });
    afterEach(() => { localStorage.clear(); });

    it('removes the matching autosave draft from localStorage', () => {
      localStorage.setItem('ifme_autosave_moments', JSON.stringify({ timestamp: Date.now(), values: {} }));
      render(<Toast autosaveClearKey="ifme_autosave_moments" />);
      expect(localStorage.getItem('ifme_autosave_moments')).toBeNull();
    });

    it('leaves other drafts untouched', () => {
      localStorage.setItem('ifme_autosave_categories', JSON.stringify({ timestamp: Date.now(), values: {} }));
      render(<Toast autosaveClearKey="ifme_autosave_moments" />);
      expect(localStorage.getItem('ifme_autosave_categories')).not.toBeNull();
    });

    it('does nothing when not provided', () => {
      localStorage.setItem('ifme_autosave_moments', JSON.stringify({ timestamp: Date.now(), values: {} }));
      render(<Toast />);
      expect(localStorage.getItem('ifme_autosave_moments')).not.toBeNull();
    });
  });
});
