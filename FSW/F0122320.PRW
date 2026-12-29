//Bibliotecas
#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} F0122320
			Inclui registro de despesas de Câmbio da tabela P61

@type  		Function
@author 	gisele.morais
@since 		30/10/2026
@version 	12.1.2510
@see 		F0122310/F050GRV_PE
@Obs		P61->P61_TIPO = 1=Repatriamento;2=Claim;3=Garantia;4=Reembolso;5=Cambio
@history	09/12/2026, Joni, Chamado 001055: P61_TIPO pela ação do lançamento (Claim 2, Garantia 3, Reembolso 4)
/*/
User Function F0122320(	lCambio		as logical )	
	
	RecLock("P61"	,.T.)
		P61->P61_FILIAL := FWxFilial("P61")
		P61->P61_ID     := FWUUIDV4()
		P61->P61_RECSE2 := SE2->( recno() )

		if lCambio
			P61->P61_TIPO	:= "5"
			P61->P61_HAWB	:= SWA->WA_HAWB
			//P61->P61_PO_DI	:= SWA->WA_PO_DI
			P61->P61_RECSWA	:= SWA->( recno() )
		Else
			P61->P61_IDP56  := P56->P56_ID
			//Chamado 001055: tipo pela ação do lançamento (antes sempre "1", Repatriamento)
			P61->P61_TIPO 	:= F2320Tipo()
		Endif

	P61->( msUnLock() )

Return(Nil)

/*/{Protheus.doc} F2320Tipo
			Chamado 001055: P61_TIPO pela ação da P56 posicionada
			(1=Repatriamento;2=Claim;3=Garantia;4=Reembolso).

@type  		Static Function
@author 	Joni
@since 		09/12/2026
@return 	character, tipo da P61
/*/
Static Function F2320Tipo()
	Local cTipo		as character
	Local nAcao		as numeric

	cTipo			:= "1"
	nAcao			:= 0

	If FindFunction("U_F0121911")
		nAcao		:= U_F0121911("ACAOIDX", P56->P56_ACAO)
	Endif

	If nAcao >= 1 .And. nAcao <= 3
		cTipo		:= cValToChar( nAcao + 1 )
	Endif

Return( cTipo )

