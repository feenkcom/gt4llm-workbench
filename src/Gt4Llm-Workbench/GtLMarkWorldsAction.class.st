"
I am the step that opens one marked world in a running agent image, or closes all its worlds, through its control channel.

I evaluate my source in the image as {{gtClass:GtLImageEvaluateAction}} does; the source comes from the image controller ({{gtMethod:GtLImageController>>#worldMarkingSource:title:tint:}}) with the title and colour of the plan's fact worldMarking. Once the image answered, the image controller notes that marking, so the monitor does not mark the worlds again for the same title and colour, and an earlier failed marking stops being a problem of the row. The image's text answer is my message. {{gtClass:GtLOpenAGtWindowPlanner}} and {{gtClass:GtLCloseWorldsPlanner}} add me.
"
Class {
	#name : 'GtLMarkWorldsAction',
	#superclass : 'GtLImageEvaluateAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLMarkWorldsAction class >> jsonType [
	^ 'session.markWorlds'
]

{ #category : 'instance creation' }
GtLMarkWorldsAction class >> label: aLabel worlds: aSelector marking: aMarking of: anImageController [
	"aMarking is the fact worldMarking: the title and the colour, as hex, that the image's worlds get."

	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'source'
					put: (anImageController
							worldMarkingSource: aSelector
							title: (aMarking at: 'title')
							tint: (Color fromHexString: (aMarking at: 'tint')));
				at: 'title' put: (aMarking at: 'title');
				at: 'tint' put: (aMarking at: 'tint');
				yourself)
]

{ #category : 'declaring' }
GtLMarkWorldsAction class >> parameters [
	^ super parameters
		, {GtLParameter named: #title kind: #string.
				GtLParameter named: #tint kind: #string}
]

{ #category : 'accessing' }
GtLMarkWorldsAction >> intent [
	^ 'evaluates the plan''s source in the image, which marks its worlds with the work session''s title and colour, and notes that marking'
]

{ #category : 'running' }
GtLMarkWorldsAction >> performIn: aStep [
	"The image's text answer is my message as it is. Once it answered, its worlds carry my title and colour: the image controller notes the marking, so a failed marking of earlier is no longer a row problem, and the monitor does not mark them again for the same title and colour."

	| aValue |
	aValue := (self endpointIn: aStep) evaluate: (self at: #source) in: aStep.
	aStep output: 'value' put: aValue.
	(self workSessionIn: aStep) imageController
		noteWorldsMarkedAs: (self at: #title) -> (self at: #tint).
	aStep message: aValue asString
]
