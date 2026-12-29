#include "protheus.ch"
#include "parmtype.ch"
#include 'Fwmvcdef.CH'

/*/{Protheus.doc} MT120OK_PE    (MATA122 - AE Chamando a Trilha de segurança)
@param  	
@author 	Antonio Oliveira
@version  	P12.1.23
@since  	13/10/2020
@return  	NIL
@obs        Ponto de entrada do MATA120
@project
@history    Salvar dados adicionais em PC
            DAC-Denilso  
			20/02/2020 - Ajustado a chamada da funcionalidade não é necessário validar variavel publica
			10/03/2020 - Incluida nova funcionalidade para gerar histórico
			21/10/2025 - Validação Completa do Acols
*/
User Function MT120OK()

	Local _lRet		:= .T.
	Local aArea		:= GetArea()
	Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS

	If ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS

   		_lRet := zMontadora()

	Else

   		_lRet := zCaoaSp() //Executa o p.e. CaoaSp
   	EndIf

	//Validação completa do ACols
	If _lRet
		_lRet := VldAcols()
	EndIf

RestArea(aArea)

Return(_lRet)

/*/{Protheus.doc} VldAcols
Validação completa do Acols. Passa em todas as linhas não deletadas.

@author		Rafael Riego
@since		21/10/2025
@return		logical, verdadeiro caso seja totalmente validado
@type		Static Function
/*/
Static Function VldAcols() As Logical

	Local aArea			As Array
	Local lOk			As Logical
	Local nLinha		As Numeric
	Local nPosCC		As Numeric
	Local nPosRateio	As Numeric
	Local nPosClas		As Numeric
	Local nPosProd		As Numeric
	Local nPosDesat		As Numeric

    aArea 		:= {SC7->(GetArea()), GetArea()}
	lOk			:= .T.
	nPosCC		:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C7_CC"})
	nPosRateio	:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C7_RATEIO"})
	nPosClas	:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C7_XTPSC"})
	nPosProd	:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C7_PRODUTO"})
	nPosDesat	:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C7_XDESATV"})

	For nLinha := 1 To Len(aCols)
		//ignora linhas deletadas
		If GdDeleted(nLinha)
			Loop
		EndIf

		//Valida todos os centros de custo linha a linha somente quando não se tem rateio
		If aCols[nLinha][nPosRateio] != "1" .And. !(lOk := U_CMVDCOM02(aCols[nLinha][nPosCC], .T.))
			Exit
		EndIf

		//Chamado 001066 - 11/12/2026 - Cont. Unitar obrigatório no item de Ativo, em todas as linhas (item trazido da SC
		//sem passar pela linha não dispara o MT120LOK). Só na inclusão e na alteração.
		If (INCLUI .Or. ALTERA) .And. nPosClas > 0 .And. nPosDesat > 0 .And.;
				!(lOk := U_F0124401("VALIDCU", aCols[nLinha][nPosClas], aCols[nLinha][nPosProd], aCols[nLinha][nPosDesat]))
			Exit
		EndIf

		//ATENÇÃO: Não adiciona código "solto" nessa função!
		//Adicionar validações abaixo seguindo a seguinte estrutura:
		/*
		If !(lOK := SuaFuncao())
			Exit
		EndIf
		*/
	Next nLinha

	AEval(aArea, {|area| RestArea(area)})

Return lOk

/*
==============================================================================================
Programa.:              zMontadora
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada Montadora
===============================================================================================
*/
Static Function zMontadora()

Local _lRet       := .T.
Local  _nOpc      := If(INCLUI,3, ;
					 IF(ALTERA,4, ;
					 5) )
Local _aEmpFil   := {"",""}
Local _cFun      := Alltrim(Funname())
Local _aHeadAux  := aClone(aHeader)
Local _aColsAux  := aClone(aCols)
Local _lJobStart := .F.
Local _cNum      := cA120Num
Local _cUsuario  := RETCODUSR()
Local _cMotivo 	 := space(255)

Begin Sequence

	// ** ************************************************************ ** //
    // **  VALIDAR CAMPOS, INFORMACOES ADICIONAIS (Enchoise / MsmGet)  ** //
    // ** ************************************************************ ** //
	If FindFunction("U_ZCOMF015")

		//_lRet := U_ZCOMF015( "PC" /*Doc*/,_nOpc, /*indica se devve mostrar somente a tela*/)
		If INCLUI
			_cMotivo := "Inclusão"
		ElseIf FwIsInCallStack("U_F0144801") //ID 448 - atualizaçao do status em elaboração
				_cMotivo := "Finalização da elaboração do pedido de compra.
		else // GAP656 - retirada essa parte do código pois a função U_TelMotivo não é mais chamada nesse momento. Agora é chamado no EICPO400. 
			If _cFun == "EICPO400" // GAP656 - Mudando a chamada do motivo
				_cMotivo := cMotivo // GAP656 - Mudando a chamada do motivo
			Else
				U_TelMotivo(@_cMotivo)
			EndIf
		Endif
		U_ZCOMF015("PC", _nOpc,, _cNum, _aHeadAux, _aColsAux, _lJobStart, _aEmpFil, _cFun, INCLUI, ALTERA, _cUsuario, _cMotivo)
	EndIf

	//--Validação somente no PC
	If IsInCallStack("MATA121")

		ZA4->( dbSetOrder(3) )
		If Type("cC7_XTPRE2") == "C" .And. !(Empty(cC7_XTPRE2))
			If !( ZA4->( dbSeek( FWxFilial("ZA4") + "SC" + cC7_XTPRE2  + "PC" + cC7_XTPREQ   )    )   )

				MSGINFO("NÃo existe Amarração para essa Solicitação de Compras X Pedido de Compras!","Atenção!")
				_lRet := .F.
				Return _lRet

			Endif

		Endif

		If Type("cC7_XTPRE2") == "C" .And. Empty(cC7_XTPREQ) 

			MSGINFO("O Pedido de Compras não pode ser gravado com o campo Tipo de Documento em Branco!","Atenção!")
			_lRet := .F.
			Return _lRet

		Endif

		//--Validações do campo e-mail do PC
		If FindFunction("U_ZCOMF029")

			_lRet := U_ZCF29PCVD()

		EndIf

	EndIf

End Sequence

Return _lRet

/*
==============================================================================================
Programa.:              zCaoaSp
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada CaoaSp
===============================================================================================
*/
Static Function zCaoaSp()

Local _lRet       	:= .T.
Local  _nOpc      	:= 	If(INCLUI,3, ;
					 	IF(ALTERA,4, ;
					 	5) )
Local _aEmpFil   := {"",""}
Local _cFun      	:= Alltrim(Funname())
Local _aHeadAux  	:= aClone(aHeader)
Local _aColsAux  	:= aClone(aCols)
Local _lJobStart := .F.
Local _cNum      	:= cA120Num
Local _cUsuario		:= RETCODUSR()
Local _cMotivo		:= space(255)

Begin Sequence

	// ** ************************************************************ ** //
    // **  VALIDAR CAMPOS, INFORMACOES ADICIONAIS (Enchoise / MsmGet)  ** //
    // ** ************************************************************ ** //
	If FindFunction("U_ZCOMF015")

		//_lRet := U_ZCOMF015( "PC" /*Doc*/,_nOpc, /*indica se devve mostrar somente a tela*/)
		If INCLUI

			_cMotivo := "Inclusão"
		ElseIf FwIsInCallStack("U_F0144801") //ID 448 - atualizaçao do status em elaboração
			_cMotivo := "Finalização da elaboração do pedido de compra.
		else // GAP656 - retirada essa parte do código pois a função U_TelMotivo não é mais chamada nesse momento. Agora é chamado no EICPO400.

			If _cFun == "EICPO400" // GAP656 - Mudando a chamada do motivo

				_cMotivo := cMotivo // GAP656 - Mudando a chamada do motivo

			Else

				U_TelMotivo(@_cMotivo)

			EndIf

		Endif

		U_ZCOMF015("PC",_nOpc,,_cNum,_aHeadAux,_aColsAux,_lJobStart,_aEmpFil,_cFun,INCLUI,ALTERA,_cUsuario,_cMotivo )

	EndIf

	//--Validação somente no PC
	If IsInCallStack("MATA121")

		//--Validações do campo e-mail do PC
		If FindFunction("U_ZCOMF029")

			_lRet := U_ZCF29PCVD()

		EndIf

	EndIf

End Sequence

Return _lRet
