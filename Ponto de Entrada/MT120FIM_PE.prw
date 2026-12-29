//#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOTVS.CH"

/*---------------------------------------------------------------------------------------
{Protheus.doc} MT120FIM
Rdmake responsável pelas atualizações quando da gravação final do Pedido de Compras 
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC - Denilso Almeida Carvalho 
@version    Nao Informado
@since      20/02/2020  
@return    	
@sample     Nao Informado
@obs        
@project    
@menu       Nao Informado
@history    DAC - 01/02/2010 
			Retirada chamada U_ZCOMF003 a mesma serra utilizada no PE TOK
			Incluida chamada U_ZCOMF015 para que na inclusão seja solicitado o Histórico
			23/11/2026 - TOTVS - Chamado 000987: sem as telas de motivo (TelMotivo/ZCOMF015) quando o pedido
			é excluído por dentro do Desfazer Revisão do contrato (CN300DesRv)
			16/12/2026 - Joni - Merge com Produção: motivo gravado também no estorno do pedido pelo EIC (EICPO400)
---------------------------------------------------------------------------------------*/

User Function MT120FIM 
	Local _nOpc    	 := PARAMIXB[1]
	Local cNumPed    := PARAMIXB[2]
	Local _nOpcA   	 := PARAMIXB[3]   
	Local _lRet		 := .T.
	Local _aEmpFil   := {"",""}
	Local _cFun      := Alltrim(Funname())
	Local _aHeadAux  := aClone(aHeader)
	Local _aColsAux  := aClone(aCols)
	Local _lJobStart := .F.
	Local _cNum      := cA120Num
	Local _cUsuario  := RETCODUSR()
	Local _cMotivo 	 := space(255)
	Local cEmailFor  := ""

	Begin Sequence
		//Somente exclusão e na confirmação
		//Chamado 000987 - no Desfazer Revisão do contrato a exclusão não é do usuário: sem telas de motivo
		If _lRet .And. _nOpc == 5 .And. _nOpcA == 1 .And. FindFunction("U_ZCOMF015") .And. !FwIsInCallStack("CN300DESRV")
			If _cFun == "EICPO400" // GAP656 - Mudando a chamada do motivo				
				_cMotivo := cMotivo // GAP656 - Mudando a chamada do motivo
			Else	
				U_TelMotivo(@_cMotivo)
			EndIf
			//Merge com Produção 16/12/2026: grava o motivo também no estorno pelo EIC (EICPO400)
			U_ZCOMF015("PC", _nOpc,, _cNum, _aHeadAux, _aColsAux, _lJobStart, _aEmpFil, _cFun, INCLUI, ALTERA, _cUsuario, _cMotivo)
		EndIf
		//--Realiza gravação no campo C7_XFORMAI dos e-mails informados no PC
		If FindFunction("U_ZCOMF029") .and. ( _nOpc == 3 .Or. _nOpc == 4 ) .and. _nOpcA == 1
			_lRet := U_ZCF029PCGR()
		Endif		
	End Sequence
	
	//Id 139 - Não apresentar tela de inclusão novamente quando o pedido ter sido incluído com sucesso
	//Inclusão + Rotina Confirmada + lGravaOK = .T. (rotina gravou) e em tela
	If (_nOpc == 3 .Or. (IIf(ValType(lCop) == "L", lCop, .F.) .And. _nOpc <> 4)) .And. _nOpcA == 1 .And. !(IsBlind()) .And. FindFunction("U_F0113901")
		U_F0113901(.T.)
		FwAlertSuccess("Pedido " + AllTrim(_cNum) + " incluído com sucesso!", "Pedido de Compra")
	EndIf

	//id 448 - Somente verifica se deve enviar email de alteração caso o status seja diferente de Em Elaboração (C7_XSTATU2 = 2)
	If !(FindFunction("U_F0144808")) .Or. !U_F0144808()
		//Id 259 - Caso pedido alterado verificar se deve enviar email novamente
		If _nOpc == 4 .And. _nOpcA == 1 .And. !(IsBlind()) .And. FindFunction("U_F0116706")
			U_F0116706(AllTrim(_cNum))
		EndIf
	Else
		//Id 448 - Atualiza campo C7_ENCER com "E" para não ser apresentado na rotina TOTVS Colaboração
		//Inclusão, Alteração e Cópia
		If _nOpc <> 2 .And. _nOpc <> 5 .And. _nOpcA == 1 .And. !(IsBlind())
			U_F0144806(_cNum)
		EndIf
	EndIf

	//Id 448 - limpa status de em elaboração da variável estática de controle
	If FindFunction("U_F0144807")
		U_F0144807(.F.)
	EndIf

	//Id 542
	If FindFunction("U_F0144810")
		U_F0144810(.F.)
	EndIf

	//Id 200 - GAP 035 - Restaura pedido de deletado e atualiza campo de status
	If _nOpc == 5 .And. _nOpcA == 1 .And. FindFunction("U_F0103505")
		U_F0103505()
		//Envia email informando que o pedido foi cancelado
		If FindFunction("U_F0103506")
			U_F0103506(_cNum)
		EndIf
	EndIf

	//Id 167 - Reset de alçada quando campos parametrizados são alterados
	If FindFunction("U_F0116702")
		//Reseta cópia do aCols realizada antes da montagem da tela
		U_F0116702()
	EndIf

	If _nOpc == 3 .And. _nOpcA == 1 .And. _lRet

		/* 
		+--------------------------------------------+
		| Denis Rodrigues 07/08/2026 -Chamado 000788 |
		| Solicitado que ao estornar a Medição deve  |
		| ser enviado o e-mail para o fornecedor do  |
		| contrato.                                  |
		+--------------------------------------------+ */
		dbSelectArea("CNC")
		dbSetOrder(1)//CNC_FILIAL+CNC_NUMERO+CNC_REVISA+CNC_CODIGO+CNC_LOJA
		If dbSeek( SC7->C7_FILIAL + SC7->C7_CONTRA + SC7->C7_CONTREV + SC7->C7_FORNECE + SC7->C7_LOJA )

			cEmailFor := AllTrim( CNC->CNC_XEMAIL )

			dbSelectArea("SC7")
			dbSetOrder(1)//C7_FILIAL+C7_NUM
			If dbSeek( xFilial("SC7") + cNumPed )

				Reclock("SC7",.F.)
					SC7->C7_XFORMAI := cEmailFor
				MsUnlock()
			EndIf  

		EndIf 
		
	EndIf 

Return(_lRet)