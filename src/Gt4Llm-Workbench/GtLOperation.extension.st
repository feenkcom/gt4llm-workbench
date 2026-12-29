Extension { #name : 'GtLOperation' }

{ #category : '*Gt4Llm-Workbench' }
GtLOperation >> workSession [
	"The work session I change: nil for an operation that is not a work session's (one on the workbench target, GtLWorkSessionOperation answers its own)."

	^ nil
]
