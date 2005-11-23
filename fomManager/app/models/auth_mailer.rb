class AuthMailer < ActionMailer::Base

  def activate(user, ip_address, activation_url)
    # When a new user account is created, this method sends is used to send the
    # user an email message asking them to click a link to validate their account
    @subject    = 'Please Validate Your New Cyberscape Account'
    @body       = {'user'               => user,
                   'ip_address'         => ip_address,
                   'activation_url'     => activation_url,
                   }
    @recipients = user.pretty_email_address
    @from       = 'Cyberscape Arena <info@cyberscapearena.com>'
  end

  def reset(user, temporary_password, ip_address, login_url)
    # If a user forgets their password, this method is used to send them them
    # an email message giving their new password
    @subject    = 'Your Cyberscape Password Has Been Reset'
    @body       = {'user'               => user,
                   'temporary_password' => temporary_password,
                   'ip_address'         => ip_address,
                   'login_url'          => login_url,   # See Rails Ticket #1138
                   }
    @recipients = user.pretty_email_address
    @from       = 'Cyberscape Arena <info@cyberscapearena.com>'
  end

  def notice(user)
    # When a user changes his/her password, this method is used to send them
    # an email notice that the password was changed (a security precaution)
    @subject      = 'Your Cyberscape Password Has Been Changed'
    @body['name'] = user.customer.full_name
    @recipients   = user.pretty_email_address
    @from         = 'Cyberscape Arena <info@cyberscapearena.com>'
  end
end
