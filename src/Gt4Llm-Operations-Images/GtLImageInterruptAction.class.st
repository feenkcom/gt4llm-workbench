"
I am an action that interrupts the busy process of an image through the image's watchdog.

The watchdog is a process of the image just below the timer's priority, above the process that keeps the image from answering, so it can suspend that process. My parameter identity ({{gtClass:GtLImageProcessAction}}) is the process identity (pid and start time) of the image the plan was made for. My check is impossible when no image process is alive, or when the image controller holds another process than the plan's, because the image restarted since.

My subclasses are the two steps of an interrupt: the request ({{gtClass:GtLRequestImageInterruptAction}}) and the wait for the watchdog's report ({{gtClass:GtLWaitForInterruptReportAction}}).
"
Class {
	#name : 'GtLImageInterruptAction',
	#superclass : 'GtLImageProcessAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'testing' }
GtLImageInterruptAction class >> isAbstract [
	^ self == GtLImageInterruptAction
]

{ #category : 'running' }
GtLImageInterruptAction >> checkOn: aController [
	"Impossible when no image process is alive, or when it is another process than the planned one (the image restarted since)."

	aController isImageAlive
		ifFalse: [ ^ GtLCheckResult
				impossible: 'no image process is alive: there is no busy process to interrupt' ].
	(self restartProblemIn: aController)
		ifNotNil: [ :aProblem | ^ GtLCheckResult impossible: aProblem ].
	^ GtLCheckResult needed: aController identity printString , ' is alive'
]

{ #category : 'accessing' }
GtLImageInterruptAction >> problemWithoutIdentity [
	^ 'the plan names no image process'
]

{ #category : 'accessing' }
GtLImageInterruptAction >> textWithoutIdentity [
	^ 'no image process'
]
