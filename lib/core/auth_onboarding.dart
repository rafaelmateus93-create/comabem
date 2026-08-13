/// Chave única usada no metadata do usuário para distinguir cadastros novos.
const onboardingPendingMetadataKey = 'onboarding_pending';

bool hasPendingOnboarding(Map<String, dynamic>? userMetadata) =>
    userMetadata?[onboardingPendingMetadataKey] == true;
