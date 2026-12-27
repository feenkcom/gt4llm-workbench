"
I plan Interrupt the busy process: an agent image that does not answer is asked to suspend the process that keeps it busy.

My kind is {{gtMethod:GtLOperationKind class>>#interruptImage}}, for an unresponsive image. Two steps on the image process the plan is for: the request to its watchdog ({{gtClass:GtLImageRequestInterruptAction}}) and the wait for its report ({{gtClass:GtLImageWaitForInterruptReportAction}}). The image then answers again with its memory intact, and holds the suspended process until the user resumes or terminates it ({{gtClass:GtLHeldProcessesPlanner}}).
"
Class {
	#name : 'GtLInterruptImagePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLInterruptImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| anIdentity |
	anIdentity := (aFacts at: 'imageIdentity')
			ifNotNil: [ :aDictionary | GtLProcessIdentity fromDictionary: aDictionary ].
	aPlan add: (GtLImageRequestInterruptAction identity: anIdentity).
	aPlan
		add: (GtLImageWaitForInterruptReportAction identity: anIdentity).
	^ aPlan
]

{ #category : 'accessing' }
GtLInterruptImagePlanner >> kindKey [
	^ #interruptImage
]
