(in-package #:ag-ui-parity)

;;; Peer plumbing lives in parity-harness; this file names ag-ui's peers.

(defparameter *harness* (ph:make-harness "ag-ui-parity")
  "AG_UI_PARITY_* overrides, peers in peers/.")

(defparameter *peer-root* (ph:harness-root *harness*)
  "Directory containing node/ and python/ peer programs.")

(defun peers-enabled-p ()
  (ph:peers-enabled-p *harness*))

(defun node-available-p ()
  (ph:node-available-p *harness* "node/http-server.mjs" "node/node_modules"))

(defun python-available-p ()
  (ph:python-available-p *harness* "python/http_server.py"))

(defun peer-available-p (kind)
  (ecase kind
    (:node (node-available-p))
    (:python (python-available-p))
    (:lisp t)))

(defun http-peer-available-p (kind)
  (peer-available-p kind))

(defun %free-port ()
  (ph:free-port))

(defun http-server-command (kind port)
  (ecase kind
    (:node (ph:node-command *harness* "http-server.mjs" (princ-to-string port)))
    (:python (ph:python-command *harness* "http_server.py" (princ-to-string port)))))

(defun http-client-command (kind url)
  (ecase kind
    (:node (ph:node-command *harness* "http-client.mjs" url))
    (:python (ph:python-command *harness* "http_client.py" url))))

(defun start-peer-http-server (kind &key (port (%free-port)) (timeout 60))
  "→ (values peer port url)."
  (let ((peer (ph:start-peer (http-server-command kind port)
                             :port port :timeout timeout)))
    (values peer port (format nil "http://127.0.0.1:~a" port))))

(defun stop-peer-http-server (peer)
  (ph:stop-peer peer))

(defmacro with-peer-http-server ((url-var kind) &body body)
  (let ((peer (gensym "PEER"))
        (port (gensym "PORT")))
    `(if (eq ,kind :lisp)
         (call-with-lisp-http-server (lambda (,url-var) ,@body))
         (multiple-value-bind (,peer ,port ,url-var)
             (start-peer-http-server ,kind)
           (declare (ignore ,port))
           (unwind-protect (progn ,@body)
             (stop-peer-http-server ,peer))))))
