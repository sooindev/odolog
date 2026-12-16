import { Field } from '@/shared/ui/form/field'
import { NativeSelect } from '@/shared/ui/form/native-select'
import { useI18n } from '@/shared/i18n/I18nContext'
import { POWERTRAINS } from '@/features/vehicles/api/types'
import type { Powertrain } from '@/features/vehicles/api/types'

/** 동력 고르기. 등록·수정 공용 */
export function PowertrainSelect({
  id,
  value,
  onChange,
}: {
  id: string
  value: Powertrain
  onChange: (value: Powertrain) => void
}) {
  const { t } = useI18n()
  return (
    <Field label={t.vehicles.form.powertrain} htmlFor={id} hint={t.vehicles.form.powertrainHint}>
      <NativeSelect id={id} value={value} onChange={(next) => onChange(next as Powertrain)}>
        {POWERTRAINS.map((powertrain) => (
          <option key={powertrain} value={powertrain}>
            {t.vehicles.form.powertrains[powertrain]}
          </option>
        ))}
      </NativeSelect>
    </Field>
  )
}
