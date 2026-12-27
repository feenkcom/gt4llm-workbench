"
I am the step that waits until the image's watchdog reports the process it suspended.

Only a report of the image's VM session counts ({{gtMethod:GtLImageEndpoint>>#waitForInterruptReport:}}), and I fail when none comes in time; the report's summary becomes my step's message.
"
Class {
	#name : 'GtLImageWaitForInterruptReportAction',
	#superclass : 'GtLImageInterruptAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageWaitForInterruptReportAction class >> jsonType [
	^ 'image.waitForInterruptReport'
]

{ #category : 'accessing' }
GtLImageWaitForInterruptReportAction >> intent [
	^ 'waits for interrupt-report.json of this VM session, which names the suspended process and its frames'
]

{ #category : 'accessing' }
GtLImageWaitForInterruptReportAction >> label [
	^ 'Wait until the image reports the interrupted process'
]

{ #category : 'running' }
GtLImageWaitForInterruptReportAction >> performIn: aStep [
	^ (self endpointIn: aStep) waitForInterruptReport: aStep
]
