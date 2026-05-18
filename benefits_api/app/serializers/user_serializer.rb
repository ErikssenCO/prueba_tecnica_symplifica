class UserSerializer
  def self.render(user)
    new(user).as_json
  end

  def initialize(user)
    @user = user
  end

  def as_json
    {
      id:         @user.id,
      email:      @user.email,
      name:       @user.name,
      created_at: @user.created_at,
      updated_at: @user.updated_at
    }
  end
end
