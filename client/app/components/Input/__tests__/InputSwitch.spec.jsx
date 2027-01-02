// @flow
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { InputMocks } from 'mocks/InputMocks';

const component = InputMocks.createInput(InputMocks.inputSwitchProps);

describe('InputSwitch', () => {
  it('renders correctly', () => {
    render(component);
    expect(screen.getByRole('switch')).toBeInTheDocument();
    expect(screen.getByRole('checkbox', { hidden: true })).toBeInTheDocument();
  });

  describe('with mouse', () => {
    it('toggles correctly', async () => {
      const user = userEvent.setup();
      render(component);
      const inputSwitch = screen.getByRole('switch');

      expect(screen.getByRole('checkbox')).not.toBeChecked();

      await user.click(inputSwitch);
      expect(screen.getByRole('checkbox')).toBeChecked();

      await user.click(inputSwitch);
      expect(screen.getByRole('checkbox')).not.toBeChecked();
    });
  });

  describe('with keyboard', () => {
    it('toggles correctly', async () => {
      render(component);
      const inputSwitch = screen.getByRole('switch');
      const user = await userEvent.setup();

      expect(screen.getByRole('checkbox')).not.toBeChecked();

      await user.tab();
      expect(inputSwitch).toHaveFocus();
      await user.keyboard('{Enter}');
      expect(screen.getByRole('checkbox')).toBeChecked();

      await user.keyboard('{Enter}');
      expect(screen.getByRole('checkbox')).not.toBeChecked();
    });
  });

  it('is named after its setting and toggles with Space', async () => {
    render(component);
    const inputSwitch = screen.getByRole('switch', {
      name: InputMocks.inputSwitchProps.label,
    });
    await userEvent.tab();
    await userEvent.keyboard(' ');
    expect(inputSwitch).toHaveAttribute('aria-checked', 'true');
  });
});
