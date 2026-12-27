const mongoose = require("mongoose");

const contactMessageSchema = new mongoose.Schema(
  {
    legacySupabaseId: {
      type: String,
      // Legacy-only ID: omit on new enquiries so the sparse unique index skips it.
      sparse: true,
      unique: true,
    },
    firstName: {
      type: String,
      required: true,
      trim: true,
    },
    lastName: {
      type: String,
      default: null,
      trim: true,
    },
    email: {
      type: String,
      required: true,
      trim: true,
      lowercase: true,
    },
    subject: {
      type: String,
      default: null,
      trim: true,
    },
    message: {
      type: String,
      required: true,
      trim: true,
    },
    notificationStatus: {
      type: String,
      enum: ["pending", "accepted", "failed", "unknown", "not_configured"],
    },
    notificationProviderId: String,
    notificationAttemptedAt: Date,
    legacyCreatedAt: Date,
    legacyUpdatedAt: Date,
  },
  {
    timestamps: true,
  },
);

module.exports =
  mongoose.models.ContactMessage ||
  mongoose.model("ContactMessage", contactMessageSchema);
