// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX: one thread owns the window, the renderer and the GL context; the emulator hands it finished pictures and goes on.
// Sending a picture to the Mali takes 7.5 ms (measured on the device), a third of a 50 Hz frame, and the CPU has cores to spare.
//
// The device loses every later picture once a GL context leaves its thread, so nothing is ever handed over: whatever touches the renderer
// runs on this thread. call() runs a function there and waits for it; post_picture() does not wait.
// The picture buffer is not copied: until the picture is uploaded, whoever draws the next one waits in wait_uploaded().
// AMIBERRY_DISPLAY_THREAD=0 in the launcher: everything on the emulator's own thread, as upstream.
// Pure C++, unit test: ports/pandory/tests/display_test.cpp
#pragma once

#include <atomic>
#include <condition_variable>
#include <cstdlib>
#include <deque>
#include <functional>
#include <mutex>
#include <thread>

namespace pandory {

class DisplayThread {
public:
	explicit DisplayThread(bool on) : m_on(on) {}

	// Is this the thread that may touch the renderer?
	bool here() const { return !m_on || std::this_thread::get_id() == m_id.load(); }
	bool on() const { return m_on; }

	// Runs f on the display thread, after everything posted before it, and returns when it is done.
	template <class F> void call(F&& f) {
		if (here()) {
			f();
			return;
		}
		bool done = false;
		std::unique_lock<std::mutex> l(m_mutex);
		push(l, [&] {
			f();
			std::lock_guard<std::mutex> g(m_mutex);
			done = true;
		});
		m_done.wait(l, [&] { return done; });
	}

	// Sends a picture: upload() reads the picture buffer, show() no longer needs it. At most one picture is under way: a second one waits.
	void post_picture(std::function<void()> upload, std::function<void()> show) {
		std::unique_lock<std::mutex> l(m_mutex);
		m_done.wait(l, [&] { return m_jobs.empty() && !m_running; });
		m_buffer_used = true;
		push(l, [this, upload = std::move(upload), show = std::move(show)] {
			upload();
			{
				std::lock_guard<std::mutex> g(m_mutex);
				m_buffer_used = false;
			}
			m_done.notify_all();
			show();
		});
	}
	// The last picture is on its way to the screen and the thread has nothing to do.
	void wait_idle() {
		if (here())
			return;
		std::unique_lock<std::mutex> l(m_mutex);
		m_done.wait(l, [&] { return m_jobs.empty() && !m_running; });
	}
	// Before drawing into the picture buffer.
	void wait_uploaded() {
		if (!m_buffer_used || here())
			return;
		std::unique_lock<std::mutex> l(m_mutex);
		m_done.wait(l, [&] { return !m_buffer_used; });
	}
	void stop() {
		{
			std::lock_guard<std::mutex> g(m_mutex);
			if (!m_thread)
				return;
			m_quit = true;
		}
		m_wake.notify_all();
		m_thread->join();
		delete m_thread;
		m_thread = nullptr;
		m_quit = false;
	}

private:
	void push(std::unique_lock<std::mutex>&, std::function<void()> job) {
		m_jobs.push_back(std::move(job));
		if (!m_thread) { // started by the first job; a plain pointer, so an exit() without stop() does not abort in a destructor
			m_thread = new std::thread([this] { run(); });
			m_id = m_thread->get_id();
		}
		m_wake.notify_one();
	}
	void run() {
		std::unique_lock<std::mutex> l(m_mutex);
		for (;;) {
			m_wake.wait(l, [&] { return !m_jobs.empty() || m_quit; });
			if (m_jobs.empty())
				return;
			auto job = std::move(m_jobs.front());
			m_jobs.pop_front();
			m_running = true;
			l.unlock();
			job();
			l.lock();
			m_running = false;
			m_done.notify_all();
		}
	}

	const bool m_on;
	std::thread* m_thread = nullptr;
	std::atomic<std::thread::id> m_id{ std::thread::id() };
	std::mutex m_mutex;
	std::condition_variable m_wake, m_done;
	std::deque<std::function<void()>> m_jobs;
	std::atomic<bool> m_buffer_used{ false };
	bool m_running = false, m_quit = false;
};

inline DisplayThread& display()
{
	static DisplayThread& d = *new DisplayThread([] {
		const char* e = std::getenv("AMIBERRY_DISPLAY_THREAD");
		return !(e && *e == '0');
	}());
	return d;
}

} // namespace pandory

// First line of a function that touches the window, the renderer or a texture: runs the function on the display thread.
#define PANDORY_ON_DISPLAY(call_) \
	if (!pandory::display().here()) { \
		pandory::display().call([&] { call_; }); \
		return; \
	}
#define PANDORY_ON_DISPLAY_RETURN(type_, call_) \
	if (!pandory::display().here()) { \
		type_ pandory_r{}; \
		pandory::display().call([&] { pandory_r = call_; }); \
		return pandory_r; \
	}
