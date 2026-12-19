voter = " (#{@voter.full_name}, Voter ##{@voter.id})" if @voter

<<~TEXT
  From: #{@email}#{voter}
  Subject: #{@subject}

  #{@message}
TEXT
