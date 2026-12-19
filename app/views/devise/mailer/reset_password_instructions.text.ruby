<<~TEXT
  Someone, hopefully you, asked to reset the password on your Ascent account.

  Choose a new password: #{edit_password_url(@resource, reset_password_token: @token)}

  This link works for #{pluralize(Devise.reset_password_within.in_hours.to_i, "hour")}. If you didn't ask, ignore this email and your password stays the same.
TEXT
