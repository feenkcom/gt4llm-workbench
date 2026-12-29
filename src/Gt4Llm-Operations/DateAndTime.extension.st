Extension { #name : 'DateAndTime' }

{ #category : '*Gt4Llm-Operations' }
DateAndTime >> gtlViewText [
	"To the second, with a space between the date and the time."

	^ (self printString first: 19) copyReplaceAll: 'T' with: ' '
]
