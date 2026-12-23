import React from 'react';
import { Sidebar, NavItem } from './Sidebar';
import { Header } from './Header';

interface ShellProps {
  currentTab: NavItem;
  onSelectTab: (tab: NavItem) => void;
  title: string;
  subtitle?: string;
  children: React.ReactNode;
  onLogout: () => void;
  /** The current user's role — controls visibility of Admin-only sidebar items. */
  userRole?: string;
}

export const Shell: React.FC<ShellProps> = ({
  currentTab,
  onSelectTab,
  title,
  subtitle,
  children,
  onLogout,
  userRole,
}) => {
  return (
    <div className="app-shell">
      <Sidebar currentTab={currentTab} onSelectTab={onSelectTab} onLogout={onLogout} userRole={userRole} />
      <div className="main-content">
        <Header title={title} subtitle={subtitle} />
        <main className="page-body">{children}</main>
      </div>
    </div>
  );
};

