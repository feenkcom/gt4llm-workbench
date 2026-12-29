Extension { #name : 'GtLStepRun' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLStepRun >> planText [
	"How the examples read a step of a plan: its label, marker and intent on one line."

	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: self label.
			self marker
				ifNotNil: [ aStream
						nextPutAll: ' — ';
						nextPutAll: self markerText ].
			self intent
				ifNotNil: [ :anIntent | 
					aStream
						nextPutAll: ': ';
						nextPutAll: anIntent ] ]
]
