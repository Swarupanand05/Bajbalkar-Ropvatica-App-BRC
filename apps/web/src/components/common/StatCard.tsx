import React from 'react';
import { LucideIcon } from 'lucide-react';

interface StatCardProps {
  label: string;
  value: string | number;
  change?: string;
  isPositive?: boolean;
  icon: LucideIcon;
  iconBg: string;
  iconColor: string;
}

export const StatCard: React.FC<StatCardProps> = ({
  label,
  value,
  change,
  isPositive = true,
  icon: Icon,
  iconBg,
  iconColor,
}) => {
  return (
    <div className="stat-card">
      <div className="stat-icon-box" style={{ background: iconBg }}>
        <Icon size={24} color={iconColor} />
      </div>
      <div>
        <div style={{ fontSize: '12px', color: 'var(--text-secondary)', fontWeight: 500 }}>{label}</div>
        <div style={{ fontSize: '24px', fontWeight: 800, color: 'var(--text-primary)', marginTop: '2px' }}>{value}</div>
        {change && (
          <div style={{ fontSize: '11px', color: isPositive ? 'var(--emerald-500)' : 'var(--accent-red)', marginTop: '4px', fontWeight: 600 }}>
            {isPositive ? '↑' : '↓'} {change} vs last week
          </div>
        )}
      </div>
    </div>
  );
};
