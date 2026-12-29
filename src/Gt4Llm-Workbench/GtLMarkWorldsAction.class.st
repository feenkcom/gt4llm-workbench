"
I am the step that opens one marked world in a running agent image, or closes all its worlds, through its control channel.

I evaluate my source in the image as {{gtClass:GtLEvaluateInImageAction}} does; the source comes from the agent image's marking ({{gtMethod:GtLWorldMarking class>>#markingSource:title:tint:}}) with the title and colour of the plan's fact worldMarking. Once the image answered, the image controller notes that marking, so the monitor does not mark the worlds again for the same title and colour, and an earlier failed marking stops being a problem of the row. The image's text answer is my message. {{gtClass:GtLOpenAGtWindowPlanner}} and {{gtClass:GtLCloseWorldsPlanner}} add me.
"
Class {
	#name : 'GtLMarkWorldsAction',
	#superclass : 'GtLEvaluateInImageAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLMarkWorldsAction class >> jsonType [
	^ 'session.markWorlds'
]

{ #category : 'instance creation' }
GtLMarkWorldsAction class >> label: aLabel worlds: aSelector marking: aMarking [
	"aMarking is the fact worldMarking: the title and the colour, as hex, that the image's worlds get."

	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'source'
					put: (GtLWorldMarking
							markingSource: aSelector
							title: (aMarking at: 'title')
							tint: (Color fromHexString: (aMarking at: 'tint')));
				at: 'title' put: (aMarking at: 'title');
				at: 'tint' put: (aMarking at: 'tint');
				yourself)
]

{ #category : 'declaring' }
GtLMarkWorldsAction class >> parameters [
	^ super parameters
		, {GtLActionParameter named: #title kind: #string.
				GtLActionParameter named: #tint kind: #string}
]

{ #category : 'accessing' }
GtLMarkWorldsAction >> intent [
	^ 'evaluates the plan''s source in the image, which marks its worlds with the work session''s title and colour, and notes that marking'
]

{ #category : 'running' }
GtLMarkWorldsAction >> performIn: aContext [
	"The image's text answer is my message as it is. Once it answered, its worlds carry my title and colour: the image controller notes the marking, so a failed marking of earlier is no longer a row problem, and the monitor does not mark them again for the same title and colour."

	| aValue |
	aValue := (self controllerIn: aContext)
			evaluate: (self at: #source)
			in: aContext.
	aContext output: 'value' put: aValue.
	(self workSessionIn: aContext) imageController
		noteWorldsMarkedAs: (self at: #title) -> (self at: #tint).
	aContext message: aValue asString
]
