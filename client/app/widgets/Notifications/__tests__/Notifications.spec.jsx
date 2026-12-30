// @flow
import React from 'react';
import { fetchWrapper } from 'utils/fetchWrapper';
import {
  render, screen, waitFor, fireEvent,
} from '@testing-library/react';
import { Notifications } from 'widgets/Notifications';

const button = <button type="button">Notifications</button>;

describe('Notifications', () => {
  it('gets notifications and clears them', async () => {
    const fetchWrapperGetSpy = jest
      .spyOn(fetchWrapper, 'get')
      .mockReturnValueOnce(Promise.resolve({ data: { signed_in: 1 } }))
      .mockReturnValueOnce(
        Promise.resolve({ data: { fetch_notifications: ['Hello'] } }),
      )
      .mockReturnValue(Promise.resolve());
    jest
      .spyOn(fetchWrapper, 'delete')
      .mockReturnValue(Promise.resolve({ data: { ok: true } }));
    render(<Notifications element={button} />);
    await waitFor(() => expect(fetchWrapperGetSpy).toHaveBeenCalledWith(
      '/notifications/signed_in',
    ));
    await waitFor(() => expect(fetchWrapperGetSpy).toHaveBeenCalledWith(
      '/notifications/fetch_notifications',
    ));
    expect(fetchWrapperGetSpy).toHaveBeenCalledTimes(3);
    expect(screen.getByText('Hello')).toBeInTheDocument();
    fireEvent.click(screen.getByText('Clear'));
    await waitFor(() => {
      expect(screen.queryByText('Hello')).not.toBeInTheDocument();
    });
  });

  it('keeps every listener on a shared Pusher connection', async () => {
    const listeners = new Set();
    const channel = {
      bind: (event, callback) => listeners.add(callback),
      unbind: (event, callback) => listeners.delete(callback),
    };
    const pusher = { subscribe: () => channel };
    jest.spyOn(fetchWrapper, 'get').mockImplementation((url) => Promise.resolve(
      url === '/notifications/signed_in'
        ? { data: { signed_in: 1 } }
        : { data: { fetch_notifications: [] } },
    ));

    const first = render(<Notifications element={button} pusher={pusher} />);
    render(<Notifications element={button} pusher={pusher} />);
    await waitFor(() => expect(listeners.size).toBe(2));

    first.unmount();
    expect(listeners.size).toBe(1);
  });
});
