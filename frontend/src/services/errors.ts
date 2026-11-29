import axios from 'axios'

import { errorMessages, messages } from '@/locales/fa-IR'
import type { ApiFieldError } from '@/types/auth'

interface ApiErrorBody {
  detail?: string
  code?: string
  errors?: ApiFieldError[]
}

const FIELD_MESSAGES: Record<string, string> = {
  phone: messages.validation.phoneInvalid,
  email: messages.validation.emailInvalid,
  full_name: messages.validation.fullNameShort,
  password: messages.validation.passwordShort,
  terms_accepted: messages.validation.termsRequired,
  identifier: messages.validation.identifierRequired,
}

function fieldMessage(errors: ApiFieldError[] | undefined): string | null {
  if (!errors?.length) return null
  const first = errors[0]
  if (!first) return null
  const key = first.field.split('.').pop() ?? first.field
  return FIELD_MESSAGES[key] ?? null
}

/** Map an API failure to a single Persian message suitable for an alert banner. */
export function resolveErrorMessage(error: unknown): string {
  if (axios.isAxiosError<ApiErrorBody>(error)) {
    if (!error.response) return messages.errors.network
    const body = error.response.data
    const mappedField = fieldMessage(body?.errors)
    if (mappedField) return mappedField
    if (body?.code && errorMessages[body.code]) return errorMessages[body.code] ?? ''
  }
  return messages.errors.generic
}
