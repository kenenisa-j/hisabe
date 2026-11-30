package com.hisabe.app.hisabe_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.util.Log

class BankSmsReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "BankSmsReceiver"

        // Callback interface for active Flutter activity
        var smsListener: ((sender: String, message: String, timestamp: Long) -> Unit)? = null

        // Whitelist of supported Ethiopian bank and mobile money sender IDs
        private val SUPPORTED_SENDERS = setOf(
            "CBE",
            "CBETXN",
            "889",
            "8R8",
            "8r8",
            "CBE_BIRR",
            "CBEBIRR",
            "COMMERCIAL",
            "127",
            "TELEBIRR",
            "ETHIOTELECOM",
            "BOA",
            "ABYSSINIA",
            "BANKOFABYSSINIA",
            "DASHENBANK",
            "DASHEN",
            "DASHN",
            "DASHNBANK",
            "AMOLE",
            "AWASHBANK",
            "AWASH",
            "OROMIABANK",
            "COOP",
            "COOPBANK",
            "SIINQEE",
            "SINQE",
            "WEGAGEN",
            "HIBRET",
            "NIB",
            "ZEMEN",
            "ENAT",
            "BUNNA",
            "BERHAN",
            "TSEDAY",
            "HIJRA",
            "ZAMZAM",
            "GADA",
            "AMHARA",
            "GLOBAL",
            "LION",
            "ANBESSA"
        )

        fun isSupportedSender(sender: String, body: String = ""): Boolean {
            val upperSender = sender.uppercase().trim()
            for (supported in SUPPORTED_SENDERS) {
                if (upperSender.contains(supported)) return true
            }

            // Fallback: Check if message body contains clear bank transaction indicators
            val lowerBody = body.lowercase()
            val hasTxWord = lowerBody.contains("credited") ||
                lowerBody.contains("debited") ||
                lowerBody.contains("transferred") ||
                lowerBody.contains("transfer") ||
                lowerBody.contains("received") ||
                lowerBody.contains("sent") ||
                lowerBody.contains("paid") ||
                lowerBody.contains("payment") ||
                lowerBody.contains("withdrawn") ||
                lowerBody.contains("withdrawal") ||
                lowerBody.contains("bought") ||
                lowerBody.contains("purchased") ||
                lowerBody.contains("deposit") ||
                lowerBody.contains("reversal") ||
                lowerBody.contains("recharged") ||
                lowerBody.contains("ተላልፏል") ||
                lowerBody.contains("ተከፍሏል") ||
                lowerBody.contains("ተቀብለዋል") ||
                lowerBody.contains("ወጪ") ||
                lowerBody.contains("ገቢ")

            val hasCurrency = lowerBody.contains("etb") ||
                lowerBody.contains("birr") ||
                lowerBody.contains("ብር") ||
                lowerBody.contains("usd") ||
                lowerBody.contains("eur") ||
                lowerBody.contains("gbp") ||
                lowerBody.contains("$") ||
                lowerBody.contains("€") ||
                lowerBody.contains("£")

            if (hasTxWord && hasCurrency) {
                return true
            }

            return false
        }

        private fun isKnownBankSender(addr: String): String? {
            val upper = addr.uppercase().trim()
            if (upper.contains("CBE") || upper.contains("889") || upper.contains("8R8") || upper.contains("COMMERCIAL") || upper.contains("CBETXN")) return "CBE"
            if (upper.contains("DASHEN") || upper.contains("DASHN") || upper.contains("AMOLE")) return "DASHEN"
            if (upper.contains("TELEBIRR") || upper.contains("127") || upper.contains("ETHIOTELECOM")) return "TELEBIRR"
            if (upper.contains("BOA") || upper.contains("ABYSSINIA")) return "BOA"
            if (upper.contains("AWASH")) return "AWASH"
            if (upper.contains("OROMIA") || upper.contains("COOP")) return "OROMIA"
            if (upper.contains("WEGAGEN")) return "WEGAGEN"
            if (upper.contains("HIBRET")) return "HIBRET"
            if (upper.contains("NIB")) return "NIB"
            if (upper.contains("ZEMEN")) return "ZEMEN"
            if (upper.contains("BERHAN")) return "BERHAN"
            if (upper.contains("SIINQEE")) return "SIINQEE"
            if (upper.contains("ENAT")) return "ENAT"
            if (upper.contains("BUNNA")) return "BUNNA"
            if (upper.contains("TSEDAY")) return "TSEDAY"
            return null
        }

        fun matchesBankFilter(address: String, body: String, filter: String?): Boolean {
            if (filter.isNullOrEmpty() || filter.equals("ALL", ignoreCase = true)) return true

            val upperFilter = filter.uppercase().trim()
            val upperAddr = address.uppercase().trim()
            val lowerBody = body.lowercase()

            val detectedSenderBank = isKnownBankSender(upperAddr)
            // Strict Cross-Bank Isolation: If the sender address explicitly belongs to another bank, NEVER match this bank filter!
            if (detectedSenderBank != null && detectedSenderBank != upperFilter) {
                return false
            }

            when (upperFilter) {
                "CBE" -> {
                    if (upperAddr.contains("CBE") || upperAddr.contains("889") || upperAddr.contains("8R8") || upperAddr.contains("COMMERCIAL") || upperAddr.contains("CBETXN")) return true
                    // Check body markers for CBE
                    return lowerBody.contains("cbetxn") ||
                        lowerBody.contains("commercial bank of ethiopia") ||
                        lowerBody.contains("banking with cbe") ||
                        lowerBody.contains("cbe.com.et") ||
                        (lowerBody.contains("cbe") && (lowerBody.contains("dear") || lowerBody.contains("account")))
                }
                "TELEBIRR" -> {
                    if (upperAddr.contains("127") || upperAddr.contains("TELEBIRR") || upperAddr.contains("TELE") || upperAddr.contains("ETHIO")) return true
                    return lowerBody.contains("telebirr") || lowerBody.contains("ethio telecom") ||
                        lowerBody.contains("transaction number is ci") || lowerBody.contains("trans. id: co") ||
                        lowerBody.contains("transaction id: cp") || lowerBody.contains("trans id: co")
                }
                "BOA" -> {
                    if (upperAddr.contains("BOA") || upperAddr.contains("ABYSSINIA")) return true
                    return lowerBody.contains("bank of abyssinia") || (lowerBody.contains("abyssinia") && lowerBody.contains("dear customer"))
                }
                "DASHEN" -> {
                    if (upperAddr.contains("DASHEN") || upperAddr.contains("DASHN") || upperAddr.contains("AMOLE")) return true
                    return lowerBody.contains("dashen bank") || lowerBody.contains("dashn") || lowerBody.contains("amole")
                }
                "AWASH" -> {
                    if (upperAddr.contains("AWASH")) return true
                    return lowerBody.contains("awash bank")
                }
                "OROMIA" -> {
                    if (upperAddr.contains("COOP") || upperAddr.contains("OROMIA")) return true
                    return lowerBody.contains("oromia bank") || lowerBody.contains("cooperative bank of oromia") || lowerBody.contains("coopbank")
                }
                else -> {
                    return upperAddr.contains(upperFilter)
                }
            }
        }
    }

    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        try {
            val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            if (messages.isNullOrEmpty()) return

            val sender = messages[0].displayOriginatingAddress ?: return
            val timestamp = messages[0].timestampMillis

            // Concatenate multi-part SMS messages
            val bodyBuilder = StringBuilder()
            for (sms in messages) {
                sms.displayMessageBody?.let { bodyBuilder.append(it) }
            }
            val fullBody = bodyBuilder.toString()

            // Privacy Filter: Only process messages from supported bank sender IDs or bank bodies
            if (!isSupportedSender(sender, fullBody)) {
                return
            }

            Log.d(TAG, "Bank SMS detected from: $sender")

            // Forward to Flutter EventChannel if listener is attached
            smsListener?.invoke(sender, fullBody, timestamp)
        } catch (e: Exception) {
            Log.e(TAG, "Error processing incoming SMS", e)
        }
    }
}
