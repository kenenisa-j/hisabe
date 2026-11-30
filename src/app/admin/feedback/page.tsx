'use client'

import { useState, useEffect } from 'react'
import Link from 'next/link'
import {
    MessageSquare,
    Star,
    CheckCircle2,
    Clock,
    AlertCircle,
    ArrowLeft,
    RefreshCw,
    Filter,
    Send,
    User,
    Paperclip,
    Sparkles,
} from 'lucide-react'

interface FeedbackItem {
    id: string
    reference_id: string
    user_id: string
    category: string
    subject: string
    description: string
    rating: number | null
    attachment_data: string | null
    status: string
    admin_response: string | null
    created_at: string
}

interface Stats {
    total: number
    new_count: number
    in_review_count: number
    resolved_count: number
    avg_rating: number
}

export default function AdminFeedbackPage() {
    const [feedbackList, setFeedbackList] = useState<FeedbackItem[]>([])
    const [stats, setStats] = useState<Stats>({
        total: 0,
        new_count: 0,
        in_review_count: 0,
        resolved_count: 0,
        avg_rating: 0,
    })
    const [loading, setLoading] = useState(true)
    const [selectedStatus, setSelectedStatus] = useState('All')
    const [selectedCategory, setSelectedCategory] = useState('All')

    // Modal state for replying
    const [replyingItem, setReplyingItem] = useState<FeedbackItem | null>(null)
    const [replyText, setReplyText] = useState('')
    const [replyStatus, setReplyStatus] = useState('Resolved')
    const [isSubmittingReply, setIsSubmittingReply] = useState(false)

    // Image preview modal
    const [previewImage, setPreviewImage] = useState<string | null>(null)

    const fetchFeedback = async () => {
        setLoading(true)
        try {
            const params = new URLSearchParams()
            if (selectedStatus !== 'All') params.set('status', selectedStatus)
            if (selectedCategory !== 'All') params.set('category', selectedCategory)

            const res = await fetch(`/api/v1/admin/feedback?${params.toString()}`)
            const json = await res.json()
            if (json.success) {
                setFeedbackList(json.data || [])
                if (json.stats) setStats(json.stats)
            }
        } catch (e) {
            console.error('Failed to load feedback:', e)
        } finally {
            setLoading(false)
        }
    }

    useEffect(() => {
        fetchFeedback()
    }, [selectedStatus, selectedCategory])

    const handleSendReply = async () => {
        if (!replyingItem) return
        setIsSubmittingReply(true)
        try {
            const res = await fetch('/api/v1/admin/feedback', {
                method: 'PATCH',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    id: replyingItem.id,
                    status: replyStatus,
                    adminResponse: replyText,
                }),
            })
            const json = await res.json()
            if (json.success) {
                setReplyingItem(null)
                setReplyText('')
                fetchFeedback()
            } else {
                alert(json.error || 'Failed to submit response')
            }
        } catch (e) {
            alert('Error updating feedback')
        } finally {
            setIsSubmittingReply(false)
        }
    }

    const getCategoryBadgeClass = (category: string) => {
        switch (category) {
            case 'Report a Problem':
                return 'bg-red-50 text-red-700 border-red-200'
            case 'Suggest an Idea':
                return 'bg-emerald-50 text-emerald-700 border-emerald-200'
            case 'Share My Experience':
                return 'bg-purple-50 text-purple-700 border-purple-200'
            default:
                return 'bg-blue-50 text-blue-700 border-blue-200'
        }
    }

    const getStatusBadgeClass = (status: string) => {
        switch (status) {
            case 'Resolved':
                return 'bg-green-100 text-green-800'
            case 'In Review':
                return 'bg-amber-100 text-amber-800'
            default:
                return 'bg-blue-100 text-blue-800'
        }
    }

    return (
        <div className="min-h-screen bg-slate-50 text-slate-800 pb-16">
            {/* Top Bar */}
            <div className="bg-white border-b border-slate-200 sticky top-0 z-30 shadow-sm">
                <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4 flex items-center justify-between">
                    <div className="flex items-center gap-3">
                        <Link
                            href="/"
                            className="p-2 rounded-lg hover:bg-slate-100 text-slate-500 hover:text-slate-800 transition"
                        >
                            <ArrowLeft className="w-5 h-5" />
                        </Link>
                        <div>
                            <div className="flex items-center gap-2">
                                <h1 className="text-xl font-bold text-slate-900">HISABE Feedback Center</h1>
                                <span className="bg-emerald-100 text-emerald-800 text-xs px-2.5 py-0.5 rounded-full font-semibold">
                                    Admin View
                                </span>
                            </div>
                            <p className="text-xs text-slate-500">
                                View feedback, bug reports, and app ratings sent by mobile & web users
                            </p>
                        </div>
                    </div>
                    <button
                        onClick={fetchFeedback}
                        disabled={loading}
                        className="flex items-center gap-2 px-3.5 py-2 text-sm font-medium bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg shadow-sm transition disabled:opacity-50"
                    >
                        <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
                        Refresh
                    </button>
                </div>
            </div>

            <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pt-8">
                {/* Stats Cards */}
                <div className="grid grid-cols-2 md:grid-cols-5 gap-4 mb-8">
                    <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-sm">
                        <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Total Received</div>
                        <div className="text-2xl font-black text-slate-900 mt-1">{stats.total}</div>
                    </div>
                    <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-sm">
                        <div className="text-xs font-semibold text-blue-600 uppercase tracking-wider">New Tickets</div>
                        <div className="text-2xl font-black text-blue-700 mt-1">{stats.new_count}</div>
                    </div>
                    <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-sm">
                        <div className="text-xs font-semibold text-amber-600 uppercase tracking-wider">In Review</div>
                        <div className="text-2xl font-black text-amber-700 mt-1">{stats.in_review_count}</div>
                    </div>
                    <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-sm">
                        <div className="text-xs font-semibold text-green-600 uppercase tracking-wider">Resolved</div>
                        <div className="text-2xl font-black text-green-700 mt-1">{stats.resolved_count}</div>
                    </div>
                    <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-sm col-span-2 md:col-span-1">
                        <div className="text-xs font-semibold text-amber-500 uppercase tracking-wider flex items-center gap-1">
                            <Star className="w-3.5 h-3.5 fill-amber-400 text-amber-400" />
                            Avg Rating
                        </div>
                        <div className="text-2xl font-black text-slate-900 mt-1">
                            {stats.avg_rating > 0 ? `${stats.avg_rating} / 5` : 'N/A'}
                        </div>
                    </div>
                </div>

                {/* Filters Row */}
                <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-sm mb-6 flex flex-wrap gap-4 items-center justify-between">
                    <div className="flex flex-wrap items-center gap-2">
                        <span className="text-xs font-bold text-slate-500 flex items-center gap-1 mr-2">
                            <Filter className="w-3.5 h-3.5" /> Filter by:
                        </span>
                        {['All', 'New', 'In Review', 'Resolved'].map((st) => (
                            <button
                                key={st}
                                onClick={() => setSelectedStatus(st)}
                                className={`px-3 py-1.5 rounded-lg text-xs font-semibold transition ${
                                    selectedStatus === st
                                        ? 'bg-slate-900 text-white'
                                        : 'bg-slate-100 hover:bg-slate-200 text-slate-700'
                                }`}
                            >
                                {st}
                            </button>
                        ))}
                    </div>

                    <div className="flex items-center gap-2">
                        <span className="text-xs font-medium text-slate-500">Category:</span>
                        <select
                            value={selectedCategory}
                            onChange={(e) => setSelectedCategory(e.target.value)}
                            className="text-xs font-semibold bg-slate-100 border-none rounded-lg px-3 py-1.5 text-slate-700 focus:ring-2 focus:ring-emerald-500"
                        >
                            <option value="All">All Categories</option>
                            <option value="Report a Problem">Report a Problem</option>
                            <option value="Suggest an Idea">Suggest an Idea</option>
                            <option value="Share My Experience">Share My Experience</option>
                            <option value="Other">Other</option>
                        </select>
                    </div>
                </div>

                {/* Feedback List */}
                {loading ? (
                    <div className="bg-white rounded-xl border border-slate-200 p-12 text-center text-slate-500">
                        <RefreshCw className="w-8 h-8 animate-spin mx-auto text-emerald-600 mb-3" />
                        Loading feedback submissions...
                    </div>
                ) : feedbackList.length === 0 ? (
                    <div className="bg-white rounded-xl border border-slate-200 p-16 text-center text-slate-500">
                        <MessageSquare className="w-12 h-12 mx-auto text-slate-300 mb-3" />
                        <h3 className="text-base font-bold text-slate-800">No Feedback Found</h3>
                        <p className="text-xs text-slate-500 mt-1">
                            No feedback items match your current filter criteria.
                        </p>
                    </div>
                ) : (
                    <div className="space-y-4">
                        {feedbackList.map((item) => (
                            <div
                                key={item.id}
                                className="bg-white rounded-xl border border-slate-200 p-5 shadow-sm hover:border-slate-300 transition"
                            >
                                <div className="flex flex-wrap items-start justify-between gap-3 mb-3">
                                    <div className="flex items-center gap-2.5">
                                        <span className="font-mono text-xs font-bold px-2 py-1 bg-slate-100 text-slate-700 rounded border border-slate-200">
                                            {item.reference_id}
                                        </span>
                                        <span
                                            className={`text-xs px-2.5 py-0.5 rounded-full font-semibold border ${getCategoryBadgeClass(
                                                item.category
                                            )}`}
                                        >
                                            {item.category}
                                        </span>
                                        <span
                                            className={`text-xs px-2.5 py-0.5 rounded-full font-semibold ${getStatusBadgeClass(
                                                item.status
                                            )}`}
                                        >
                                            {item.status}
                                        </span>
                                        {item.rating && (
                                            <div className="flex items-center gap-0.5 bg-amber-50 text-amber-700 px-2 py-0.5 rounded border border-amber-200 text-xs font-bold">
                                                <Star className="w-3 h-3 fill-amber-400 text-amber-400" />
                                                {item.rating}/5
                                            </div>
                                        )}
                                    </div>
                                    <div className="text-xs text-slate-400">
                                        {new Date(item.created_at).toLocaleString()}
                                    </div>
                                </div>

                                <h3 className="text-base font-bold text-slate-900 mb-1.5">{item.subject}</h3>
                                <p className="text-sm text-slate-600 whitespace-pre-wrap leading-relaxed mb-4">
                                    {item.description}
                                </p>

                                {/* Attachment if available */}
                                {item.attachment_data && (
                                    <div className="mb-4">
                                        <button
                                            onClick={() =>
                                                setPreviewImage(
                                                    item.attachment_data!.startsWith('data:')
                                                        ? item.attachment_data!
                                                        : `data:image/png;base64,${item.attachment_data}`
                                                )
                                            }
                                            className="inline-flex items-center gap-2 text-xs font-semibold text-emerald-700 hover:text-emerald-800 bg-emerald-50 px-3 py-1.5 rounded-lg border border-emerald-200 transition"
                                        >
                                            <Paperclip className="w-3.5 h-3.5" />
                                            View Attached Screenshot
                                        </button>
                                    </div>
                                )}

                                {/* Admin Response if present */}
                                {item.admin_response && (
                                    <div className="bg-emerald-50 border border-emerald-200 rounded-lg p-3.5 mb-3 text-xs">
                                        <div className="font-bold text-emerald-900 flex items-center gap-1.5 mb-1">
                                            <Sparkles className="w-3.5 h-3.5 text-emerald-600" />
                                            Your Response to User:
                                        </div>
                                        <p className="text-emerald-800 whitespace-pre-wrap">{item.admin_response}</p>
                                    </div>
                                )}

                                {/* Bottom info & Action */}
                                <div className="flex flex-wrap items-center justify-between pt-3 border-t border-slate-100 gap-3">
                                    <div className="flex items-center gap-1.5 text-xs text-slate-500">
                                        <User className="w-3.5 h-3.5" />
                                        <span>User ID:</span>
                                        <code className="text-slate-700 font-mono text-[11px] bg-slate-100 px-1.5 py-0.5 rounded">
                                            {item.user_id}
                                        </code>
                                    </div>

                                    <button
                                        onClick={() => {
                                            setReplyingItem(item)
                                            setReplyText(item.admin_response || '')
                                            setReplyStatus(item.status === 'Resolved' ? 'Resolved' : 'In Review')
                                        }}
                                        className="text-xs font-bold px-3 py-1.5 bg-slate-100 hover:bg-slate-200 text-slate-800 rounded-lg transition"
                                    >
                                        {item.admin_response ? 'Edit Response' : 'Reply & Update Status'}
                                    </button>
                                </div>
                            </div>
                        ))}
                    </div>
                )}
            </div>

            {/* Modal: Reply to Feedback */}
            {replyingItem && (
                <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4">
                    <div className="bg-white rounded-2xl max-w-lg w-full p-6 shadow-xl border border-slate-200">
                        <h2 className="text-lg font-bold text-slate-900 mb-1">
                            Respond to Feedback ({replyingItem.reference_id})
                        </h2>
                        <p className="text-xs text-slate-500 mb-4">
                            Your response will appear immediately in the user&apos;s mobile app under &quot;My Feedback History&quot;.
                        </p>

                        <div className="mb-4">
                            <label className="block text-xs font-bold text-slate-700 mb-1.5">Update Status</label>
                            <div className="flex gap-2">
                                {['New', 'In Review', 'Resolved'].map((st) => (
                                    <button
                                        key={st}
                                        type="button"
                                        onClick={() => setReplyStatus(st)}
                                        className={`px-3 py-1.5 text-xs font-semibold rounded-lg border transition ${
                                            replyStatus === st
                                                ? 'bg-emerald-600 text-white border-emerald-600'
                                                : 'bg-white text-slate-700 border-slate-200 hover:bg-slate-50'
                                        }`}
                                    >
                                        {st}
                                    </button>
                                ))}
                            </div>
                        </div>

                        <div className="mb-5">
                            <label className="block text-xs font-bold text-slate-700 mb-1.5">
                                Response Message to User
                            </label>
                            <textarea
                                rows={4}
                                value={replyText}
                                onChange={(e) => setReplyText(e.target.value)}
                                placeholder="Thank you for reporting this! We have deployed a fix in the latest update..."
                                className="w-full text-sm rounded-xl border-slate-200 border p-3 focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                            />
                        </div>

                        <div className="flex items-center justify-end gap-2.5">
                            <button
                                type="button"
                                onClick={() => setReplyingItem(null)}
                                className="px-4 py-2 text-xs font-semibold text-slate-600 hover:text-slate-800 transition"
                            >
                                Cancel
                            </button>
                            <button
                                type="button"
                                onClick={handleSendReply}
                                disabled={isSubmittingReply}
                                className="flex items-center gap-1.5 px-4 py-2 text-xs font-bold bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl shadow-sm transition disabled:opacity-50"
                            >
                                <Send className="w-3.5 h-3.5" />
                                {isSubmittingReply ? 'Saving...' : 'Send Response'}
                            </button>
                        </div>
                    </div>
                </div>
            )}

            {/* Modal: Screenshot Preview */}
            {previewImage && (
                <div
                    className="fixed inset-0 bg-black/75 z-50 flex items-center justify-center p-4 cursor-pointer"
                    onClick={() => setPreviewImage(null)}
                >
                    <div className="max-w-2xl max-h-[85vh] bg-white p-2 rounded-xl overflow-hidden shadow-2xl">
                        {/* eslint-disable-next-line @next/next/no-img-element */}
                        <img
                            src={previewImage}
                            alt="Attached screenshot"
                            className="max-h-[80vh] w-auto object-contain rounded"
                        />
                    </div>
                </div>
            )}
        </div>
    )
}
