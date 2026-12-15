"
I am the plan of Interrupt the busy process, for an image that does not respond: I ask the image's watchdog, through a file it reads from the timer's priority, to suspend the process that keeps the image busy, and wait for its report. The image then answers again and keeps its in-memory state; the work session offers to resume or terminate the suspended process.
"
Class {
	#name : 'GtLImageInterrupt',
	#superclass : 'GtLWorkSessionPlan',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'steps' }
GtLImageInterrupt >> addInterruptImageStepsTo: anOperation [
	(anOperation
		addStep: 'Ask the watchdog to suspend the busy process'
		do: [ :aStep | self requestInterrupt ])
		intent: 'writes interrupt-request.json into the session folder; the image''s watchdog reads it from the timer''s priority and suspends the process that keeps the image from answering; nothing is lost: the process can be resumed or terminated'.
	(anOperation
		addStep: 'Wait until the image reports the interrupted process'
		do: [ :aStep | self waitForReport: aStep ])
		intent: 'waits for interrupt-report.json of this VM session, which names the suspended process and its frames'
]

{ #category : 'steps' }
GtLImageInterrupt >> requestInterrupt [
	(workSession directory / GtLInterruptedProcess fileName) ensureDelete.
	GtLImageWatchdog
		requestInterruptIn: workSession directory
		vmSessionId: self vmSessionId
]

{ #category : 'accessing' }
GtLImageInterrupt >> vmSessionId [
	^ workSession imageProcess identity vmSessionId
]

{ #category : 'steps' }
GtLImageInterrupt >> waitForReport: aStep [
	| aReport |
	aStep
		waitFor: 'the watchdog''s interrupt report'
		until: [ (aReport := workSession interruptedProcess) notNil ]
		timeout: workSession workbench settings unresponsiveAfter.
	aReport
		ifNil: [ self
				error: 'the watchdog did not answer: nothing runs at its priority (the VM is stopped, blocked in a call, or busy at the timer''s priority); Stop or Kill it' ].
	aStep message: aReport summaryText
]
