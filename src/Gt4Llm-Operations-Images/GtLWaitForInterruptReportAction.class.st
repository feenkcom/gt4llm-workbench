"
I am the step that waits until the image's watchdog reports the process it suspended.

Only a report of the image's VM session counts ({{gtMethod:GtLImageController>>#waitForInterruptReport:}}), and I fail when none comes in time; the report's summary becomes my step's message.
"
Class {
	#name : 'GtLWaitForInterruptReportAction',
	#superclass : 'GtLImageInterruptAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLWaitForInterruptReportAction class >> jsonType [
	^ 'image.waitForInterruptReport'
]

{ #category : 'accessing' }
GtLWaitForInterruptReportAction >> intent [
	^ 'waits for interrupt-report.json of this VM session, which names the suspended process and its frames'
]

{ #category : 'accessing' }
GtLWaitForInterruptReportAction >> label [
	^ 'Wait until the image reports the interrupted process'
]

{ #category : 'running' }
GtLWaitForInterruptReportAction >> performIn: aContext [
	^ (self controllerIn: aContext) waitForInterruptReport: aContext
]
