package org.telegram.messenger;

import org.telegram.tgnet.ConnectionsManager;

public class CaptchaController {

    public static void request(int currentAccount, int requestToken, int generation, String action, String key_id) {
        FileLog.d("CaptchaController: reCAPTCHA is not available in this build, reporting failure to the server");
        ConnectionsManager.native_receivedCaptchaResult(currentAccount, requestToken, generation, "RECAPTCHA_FAILED_UNAVAILABLE");
    }
}
