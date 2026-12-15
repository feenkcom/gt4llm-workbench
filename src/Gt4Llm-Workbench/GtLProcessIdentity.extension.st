Extension { #name : 'GtLProcessIdentity' }

{ #category : '*Gt4Llm-Workbench' }
GtLProcessIdentity >> isAliveIn: aProcessRunner [
	^ self isSameAs: (aProcessRunner identityOf: pid)
]
