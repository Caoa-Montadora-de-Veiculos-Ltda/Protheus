#include 'protheus.ch'
#include 'parmtype.ch'
#include 'TOTVS.ch'
#include "topconn.ch"
#include "tbiconn.ch"
#include "apwebsrv.ch"
#include "apwebex.ch"

static _aErr

/*
=====================================================================================
Programa.:              ZSAPF007
Autor....:              Joni Lima do Carmo
Data.....:              20/02/2019
Descricao / Objetivo:   WS Server de Inclusão de Lancto Contabil 
Doc. Origem:            MIT044 - R03PT - Especificação de Personalização - SAP - 07 - Contábil SAP x Protheus V3
Solicitante:            CAOA
Uso......:              Integrações SAP vs Protheus
Obs......:				WS ja deve estar com alguma filial Aberta adicionada a Empresa na mensagem
=====================================================================================
*/ 

WSSERVICE ZSAPF007 DESCRIPTION "Inclusão Lancto Contabil" NAMESPACE "http://www.totvs.com.br/ZSAPF007"
	
	WSDATA WSDADOS 	 as SAP07_LANCTO
	WSDATA WSRETORNO as SAP07_RETORNO
	
	WSMETHOD IncLancto DESCRIPTION "Inclusão Lancto Contabil"
	
ENDWSSERVICE


/*
=====================================================================================
Metodo:              	IncLancto
Data.....:           	20/02/2019
Descricao / Objetivo:   Metodo para Inclusão do Lancto contabil vindos do SAP
=====================================================================================
*/
WSMETHOD IncLancto WSRECEIVE WSDADOS WSSEND WSRETORNO WSSERVICE ZSAPF007
	
	Local bError 	:= ErrorBlock( { |oError| MyError( oError ) } )
	Local aRetorno	:= {}
	Local _cEmpresa := "01"
	Local cxFilial	:= "2010033001"
	Private _cFilAtu	:= ::WSDADOS:cabecalho:FilialProtheus

	BEGIN SEQUENCE
		
		cFilAnt := cxFilial
		if _cFilAtu == cxFilial

			RpcClearEnv()
			RPCSetType(3)
			RpcSetEnv(_cEmpresa, _cFilAtu,,,,GetEnvServer(),{ })
			
			Conout("[ZSAPF007] Conectando " + DTOC(dDATABASE) + " - " + TIME() )
			
			aRetorno := xIncCT2(::WSDADOS)

			Conout("[ZSAPF007] Disconetando  " + DTOC(dDATABASE) + " - " + TIME() )		
		else
		
			AADD(aRetorno, "3"	 )//Status
			AADD(aRetorno, "Empresa Protheus não encontrada: " + _cFilAtu )//Msg
		
		ENDIF
	RECOVER
		Conout('Problema Ocorreu as Horas: ' + TIME() )
	END SEQUENCE
	
	ErrorBlock( bError )

	If ValType(_aErr) == 'A'
		aRetorno := _aErr
	EndIf	

	If !Empty(aRetorno)  
		::WSRETORNO:STATUS  := aRetorno[1]
		::WSRETORNO:MSG	    := aRetorno[2]
	EndIf
		
Return .T.

/*
===========================================================================================================================================
Função:              	xIncCT2 //CMVIDSAP
Data.....:           	20/02/2019
Descricao / Objetivo:   Função que recebe/Trata as informações para chamada do Execauto CTBA102 (Inclusão de lancto contabil) 
============================================================================================================================================
*/
Static Function xIncCT2(oDados)

	Local aRet		:= {}
	Local lRet 		:= .T.
	
	Local cLote 	:= SUPERGETMV("CMV_LCTSAP", Nil, "009900")
	Local cSubLote	:= "001"
	Local cDoc		:= ""
	Local cErro 	:= ""
	//Local CTF_LOCK	:= 0
	
	Local nTamHis 	:= TamSX3("CT2_HIST")[1] 
	
	Local nI 		:= 0

	Local aErro 	:= {}
	Local aItem		:= {}
	Local aItens 	:= {}
	Local aCab 		:= {}
	
	//Local oSubLote
	//Local oDoc
	//Local oLote

	Local dDataLanc := StoD(oDados:cabecalho:DataLancto) 
	Local aCont		:= nil
		
	private lMsHelpAuto     := .T. // Se .T. direciona as mensagens de help para o arq. de log
	private lMsErroAuto     := .F.
	private lAutoErrNoFile  := .T. // Precisa estar como .T. para GetAutoGRLog() retornar o array com erros
	Private lSubLote 		:= Empty(cSubLote)

	
	If !LockByName(oDados:cabecalho:LoteSAP,.T.,.T.)
		cErro	+= "Lancto Contabil em excução aguarde um momento, Lote: " + Alltrim(oDados:cabecalho:LoteSAP) + CRLF 
		lRet	:= .F.
	endif

	If lRet 
		aCont := xValGer(oDados)//Validações para processeguir com o lançamento
		
		If Empty(aCont) //se a Função retornar um array em branco quer dizer que não encontrou nenhum erro
		
			//C050Next(dDataLanc,@cLote,@cSubLote,@cDoc,oLote,oSubLote,oDoc,@CTF_LOCK,3,1)//Função padrão para retornar SubLote e Documento
			
			cDoc := U_GetCTFDoc(dDataLanc,cLote,cSubLote)
			
			//Dados Cabeçalho
			AADD(aCab,{'DDATALANC' 	, dDataLanc 							,NIL})
			AADD(aCab,{'CLOTE' 		, cLote 								,NIL})
			AADD(aCab,{'CSUBLOTE' 	, cSubLote 								,NIL})
			AADD(aCab,{'CDOC' 		, cDoc									,NIL})
			AADD(aCab,{'CPADRAO' 	, '' 									,NIL})
			AADD(aCab,{'NTOTINF' 	, 0 									,NIL})
			AADD(aCab,{'NTOTINFLOT' , 0 									,NIL})		
			
			For nI := 1 to len( oDados:itens )
				
				aItem := {}
				
				//AADD(aItem,{'CT2_FILIAL' 	 , oDados:cabecalho:FilialProtheus 						, NIL})
				AADD(aItem,{'CT2_FILIAL' 	 , _cFilAtu             								, NIL})
				AADD(aItem,{'CT2_LINHA'  	 , oDados:itens[nI]:Item 		   						, NIL})
				AADD(aItem,{'CT2_DC'  	 	 , oDados:itens[nI]:TipoLancto	   						, NIL})
				AADD(aItem,{'CT2_MOEDLC'	 ,'01' 							   						, NIL})
				AADD(aItem,{'CT2_TPSALD'	 ,'1' 							   						, NIL})
				AADD(aItem,{'CT2_VALOR'	  	 , oDados:itens[nI]:Valor	   			   				, NIL})
				AADD(aItem,{'CT2_ORIGEM'  	 , "INTSAP - " + dToc(dDataBase) + " - " + Time()		, NIL})
				AADD(aItem,{'CT2_XSAP' 	 	 , oDados:cabecalho:LoteSAP		 						, NIL})
				AADD(aItem,{'CT2_XANOSA' 	 , Substr(AllTrim(oDados:cabecalho:DataLancto),1,4) 	, NIL})
				AADD(aItem,{'CT2_HIST'  	 , SubStr(oDados:itens[nI]:Historico,1,nTamHis) 		, NIL})
				
				If !Empty(oDados:itens[nI]:ContaDebito)
					AADD(aItem,{'CT2_DEBITO'  , oDados:itens[nI]:ContaDebito		   	, NIL})
					
					If !Empty(oDados:itens[nI]:CNPJCliForDebito)
						AADD(aItem,{'CT2_AT01DB'  	 , xEncCod(Alltrim(oDados:itens[nI]:CNPJCliForDebito),Iif(SubStr(oDados:itens[nI]:ContaDebito,1,1) == "1","C","F"))	   , NIL})
					EndIf
				EndIf
				
				If !Empty(oDados:itens[nI]:ContaCredito)
					AADD(aItem,{'CT2_CREDIT'  , oDados:itens[nI]:ContaCredito	   		, NIL})
					
					If !Empty(oDados:itens[nI]:CNPJCliForCredito)
						AADD(aItem,{'CT2_AT01CR'  	 , xEncCod(Alltrim(oDados:itens[nI]:CNPJCliForCredito),Iif(SubStr(oDados:itens[nI]:ContaCredito,1,1) == "1","C","F"))	   , NIL})
					EndIf				
				EndIf
				
				If !Empty(oDados:itens[nI]:CentroCustoDebito)
					AADD(aItem,{'CT2_CCD'	  , oDados:itens[nI]:CentroCustoDebito		, NIL})
				EndIf
				
				If !Empty(oDados:itens[nI]:CentroCustoCredito)
					AADD(aItem,{'CT2_CCC'	  , oDados:itens[nI]:CentroCustoCredito		, NIL})
				EndIf
				If !Empty(oDados:itens[nI]:ItemContaDebito)
					AADD(aItem,{'CT2_ITEMD'   , oDados:itens[nI]:ItemContaDebito		, NIL})
				EndIf
				
				If !Empty(oDados:itens[nI]:ItemContaCredito)
					AADD(aItem,{'CT2_ITEMC'  	 , oDados:itens[nI]:ItemContaCredito	, NIL})
				EndIf
				
				If !Empty(oDados:itens[nI]:ClasseValorDebito)
					AADD(aItem,{'CT2_CLVLDB'  	 , oDados:itens[nI]:ClasseValorDebito	, NIL})
				EndIf
				
				If !Empty(oDados:itens[nI]:ClasseValorCredito)
					AADD(aItem,{'CT2_CLVLCR'  	 , oDados:itens[nI]:ClasseValorCredito	, NIL})
				EndIf
					
				AADD(aItens,aItem)
						
			Next nI
		
			MSExecAuto( {|X,Y,Z| CTBA102(X,Y,Z)} ,aCab ,aItens, 3)
			If lMsErroAuto <> Nil 
				If !lMsErroAuto
					AADD(aRet, "1"	 )//Status
					AADD(aRet, "Lancto Incluido com Sucesso" )//Msg
				Else
					aErro := GetAutoGRLog() // Retorna erro em array
					cErro := ""
			
					for nI := 1 to len(aErro)
						cErro += aErro[ nI ] + CRLF
						
					next nI
					
					IF "AJUDA:" $ cErro
						AADD(aRet, "1"	 )//Status
						AADD(aRet, "Lancto Incluido com Sucesso" )//Msg
					ELSE
						AADD(aRet, "2"	 )//Status
						AADD(aRet, cErro )//Msg
					EndIf
					Memowrite('\Data\' + cDoc + '_' + Dtos(Date()) + ".log",cErro )
		
				EndIf
			EndIf
		Else
			aRet := aCont
		EndIf
	Else
		AADD(aRet, "2"	 )//Status
		AADD(aRet, cErro )//Msg
	EndIf

	If lRet
		UnLockByName(oDados:cabecalho:LoteSAP,.T.,.T.)
	EndIf

Return aRet


  /*/{Protheus.doc} xValGer(oDados)
	(long_description)
	@type  Static Function
	@author user
	@since 27/10/2025
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function xValGer(oDados)
	
	Local aArea 	:= GetArea()
	Local aAreaCT1	:= CT1->(GetArea())
	
	Local lRet		:= .T.
	Local cMsgErro	:= "Erro: " + CRLF
	Local cMsgAviso	:= "Aviso: " + CRLF
	
	Local lAviso    := .F.
	Local aRet 		:= {}
	Local ni		:= 1
	Local qtdReg	:= 0
	
	Local nValDeb	:= 0
	Local nValCre	:= 0
	Local nNumLin	:= SUPERGETMV("MV_NUMLIN",Nil,996)
	
	//Variaveis para auxiliar na validação contabil
	Local cContaDebito  := ""
	Local cCustoDebito  := ""
	Local cItemDebito   := ""
	Local cCLVLDebito	:= ""
	
	Local cContaCredito := ""
	Local cCustoCredito := ""
	Local cItemCredito  := ""
	Local cCLVLCredito	:= ""
	
	dbSelectArea("CT1")
	dbSelectArea("CTT")
	dbSelectArea("CTD")
	dbSelectArea("CT2")
	dbSelectArea("CTH")

	CT2->(DbOrderNickName("CMVIDSAP"))//CT2_FILIAL+CT2_XSAP

	If Empty(oDados:cabecalho:LoteSAP)
		cMsgErro += "Lote SAP não informado" + CRLF 
		lRet	:= .F.	
	EndIf

	If Empty(oDados:cabecalho:DataLancto)
		cMsgErro += "Data do lançamento não informada" + CRLF 
		lRet	:= .F.
	EndIf

	If lRet
		//If (CT2->(DbSeek( xFilial("CT2") + oDados:cabecalho:LoteSAP + Substr(AllTrim(oDados:cabecalho:DataLancto),1,4) )))
		If fIDSAP(oDados:cabecalho:LoteSAP ,Substr(AllTrim(oDados:cabecalho:DataLancto),1,4) ) 
			//cMsgErro += "Lancto Contabil Já existe na base, Lote: " + Alltrim(oDados:cabecalho:LoteSAP) + CRLF 
			cMsgAviso += "Lancto Contabil Já existe na base, Lote: " + Alltrim(oDados:cabecalho:LoteSAP) + CRLF 
			lRet	:= .F.
			lAviso  := .T.
		EndIf
	EndIf
	
	If lRet
		If !(CtbValiDt( nil , StoD(oDados:cabecalho:DataLancto) ))
			cMsgErro += "O Status deste período não permite digitação. Verifique o status do calendário para essa data" + CRLF 
			lRet	:= .F.
		EndIf	
	EndIf
	
	IF lRet
	For nI := 1 to Len( oDados:itens )
		
		//Quantidade de Linhas
		qtdReg++

		If Empty(oDados:itens[nI]:Item)
			cMsgErro += "Item não informado" + CRLF
			lRet	:= .F.			
		EndIf

		If Empty(oDados:itens[nI]:TipoLancto)
			cMsgErro += "Tipo de Lançamento não informado" + CRLF
			lRet	:= .F.			
		Else
			If !(oDados:itens[nI]:TipoLancto $ "1|2")
				cMsgErro += "Tipo de Lançamento Inconsistente, deve ser 1=Debito ou 2=Credito" + CRLF
				lRet	:= .F.					
			Else
				If oDados:itens[nI]:TipoLancto == "1"
					nValDeb	+= oDados:itens[nI]:Valor
				ElseIf oDados:itens[nI]:TipoLancto == "2"
					nValCre	+= oDados:itens[nI]:Valor
				EndIf
			EndIf  
		EndIf
		
		If oDados:itens[nI]:Valor <= 0
			cMsgErro += "Valor do lançamento deve ser maior que Zero" + CRLF
			lRet	:= .F.
		EndIf
		
		//Validação conta Debito
		If !Empty(oDados:itens[nI]:ContaDebito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cContaDebito := oDados:itens[nI]:ContaDebito
			cContaDebito := fTamSx3(cContaDebito,"CT1_CONTA")
			
			CT1->(dbSetOrder(1))//CT1_FILIAL+CT1_CONTA
			//If CT1->(dbSeek(xFilial("CT1") + oDados:itens[nI]:ContaDebito))
			If CT1->(dbSeek(xFilial("CT1") + cContaDebito))
				If CT1->CT1_BLOQ == "1"//Bloqueado
					cMsgErro += "Conta Debito Esta Bloqueada Conta:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
					lRet	:= .F.							
				EndIf
				
				If AllTrim(CT1->CT1_CONTA) $ '1120101001|1120101008|2110101001|2110101003|2110101004'
					If Empty(oDados:itens[nI]:CNPJCliForDebito)
						cMsgErro 	+= "CNPJ não informado para conta de cliente/fornecedor" + CRLF
						lRet		:= .F.					
					EndIf
				EndIf
				
				If CT1->CT1_CCOBRG == "1"
					If Empty(oDados:itens[nI]:CentroCustoDebito)
						cMsgErro += "CC está vazio, CC é Obrigatorio Nessa Conta Contabil, conta Debito:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ITOBRG == "1"
					If Empty(oDados:itens[nI]:ItemContaDebito)
						cMsgErro += "Item Contabil está vazio, Item Contabil é Obrigatorio Nessa Conta Contabil, conta Debito:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_CLOBRG == "1"
					If Empty(oDados:itens[nI]:ClasseValorDebito)
						cMsgErro += "Classe está vazia, Classe é Obrigatorio Nessa Conta Contabil, conta Debito:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf			

				If CT1->CT1_ACCUST == "2"
					If !Empty(oDados:itens[nI]:CentroCustoDebito)
						cMsgErro += "CC está preenchido, Conta Contábil não aceita Centro de Custo, conta Debito:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ACITEM == "2"
					If !Empty(oDados:itens[nI]:ItemContaDebito)
						cMsgErro += "Item Contabil está preenchido, Conta Contábil não aceita Item Contabil, conta Debito:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ACCLVL == "2"
					If !Empty(oDados:itens[nI]:ClasseValorDebito)
						cMsgErro += "Classe está preenchido, Conta Contábil não aceita Classe, conta Debito:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf			
			
			Else
				cMsgErro += "Conta Debito Não Existe Conta:" + Alltrim(oDados:itens[nI]:ContaDebito) + CRLF 
				lRet	 := .F.
			EndIf
		Else
			If oDados:itens[nI]:TipoLancto == "1"
				cMsgErro += "Conta Debito Não Informada:" + CRLF 
				lRet	 := .F.
			EndIf
		EndIf

		//Validação conta Credito
		If !Empty(oDados:itens[nI]:ContaCredito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cContaCredito := oDados:itens[nI]:ContaCredito
			cContaCredito := fTamSx3(cContaCredito,"CT1_CONTA")
			
			CT1->(dbSetOrder(1))//CT1_FILIAL+CT1_CONTA
			//If CT1->(dbSeek(xFilial("CT1") + oDados:itens[nI]:ContaCredito))
			If CT1->(dbSeek(xFilial("CT1") + cContaCredito))
				If CT1->CT1_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Conta Credito Esta Bloqueada Conta:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF
					lRet		:= .F.
				EndIf

				If AllTrim(CT1->CT1_CONTA) $ '1120101001|1120101008|2110101001|2110101003|2110101004'
					If Empty(oDados:itens[nI]:CNPJCliForCredito)
						cMsgErro 	+= "CNPJ não informado para conta de cliente/fornecedor" + CRLF
						lRet		:= .F.					
					EndIf
				EndIf

				If CT1->CT1_CCOBRG == "1"
					If Empty(oDados:itens[nI]:CentroCustoCredito)
						cMsgErro += "CC está vazio, CC é Obrigatorio Nessa Conta Contabil, conta Credito:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ITOBRG == "1"
					If Empty(oDados:itens[nI]:ItemContaCredito)
						cMsgErro += "Item Contabil está vazio, Item Contabil é Obrigatorio Nessa Conta Contabil, conta Credito:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_CLOBRG == "1"
					If Empty(oDados:itens[nI]:ClasseValorCredito)
						cMsgErro += "Classe está vazia, Classe é Obrigatorio Nessa Conta Contabil, conta Credito:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ACCUST == "2"
					If !Empty(oDados:itens[nI]:CentroCustoCredito)
						cMsgErro += "CC está preenchido, Conta Contábil não aceita Centro de Custo, conta Credito:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ACITEM == "2"
					If !Empty(oDados:itens[nI]:ItemContaCredito)
						cMsgErro += "Item Contabil está preenchido, Conta Contábil não aceita Item Contabil, conta Credito:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf

				If CT1->CT1_ACCLVL == "2"
					If !Empty(oDados:itens[nI]:ClasseValorCredito)
						cMsgErro += "Classe está preenchido, Conta Contábil não aceita Classe, conta Credito:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF 
						lRet	:= .F.							
					EndIf
				EndIf			

			Else
				cMsgErro 	+= "Conta Credito Não Existe Conta:" + Alltrim(oDados:itens[nI]:ContaCredito) + CRLF
				lRet		:= .F.		
			EndIf
		Else
			If oDados:itens[nI]:TipoLancto == "2"
				cMsgErro += "Conta Credito Não Informada:" + CRLF 
				lRet	 := .F.
			EndIf
		EndIf
		
		//Validação CC de Debito
		If !Empty(oDados:itens[nI]:CentroCustoDebito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cCustoDebito := oDados:itens[nI]:CentroCustoDebito
			cCustoDebito := fTamSx3(cCustoDebito,"CTT_CUSTO")

			CTT->(dbSetOrder(1))//CTT_FILIAL+CTT_CUSTO
			//If CTT->(dbSeek(xFilial("CTT") + oDados:itens[nI]:CentroCustoDebito))
			If CTT->(dbSeek(xFilial("CTT") + cCustoDebito))
				If CTT->CTT_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Centro Custo Debito Esta Bloqueado CC:" + Alltrim(oDados:itens[nI]:CentroCustoDebito) + CRLF
					lRet		:= .F.
				EndIf
			Else
				cMsgErro 	+= "Centro Custo Debito Não Existe CC:" + Alltrim(oDados:itens[nI]:CentroCustoDebito) + CRLF
				lRet		:= .F.
			EndIf
		EndIf

		//Validação CC de Credito
		If !Empty(oDados:itens[nI]:CentroCustoCredito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cCustoCredito := oDados:itens[nI]:CentroCustoCredito
			cCustoCredito := fTamSx3(cCustoCredito,"CTT_CUSTO")

			CTT->(dbSetOrder(1))//CTT_FILIAL+CTT_CUSTO
			//If CTT->(dbSeek(xFilial("CTT") + oDados:itens[nI]:CentroCustoCredito))
			If CTT->(dbSeek(xFilial("CTT") + cCustoCredito))
				If CTT->CTT_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Centro Custo Credito Esta Bloqueado CC:" + Alltrim(oDados:itens[nI]:CentroCustoCredito) + CRLF
					lRet		:= .F.
				EndIf
			Else
				cMsgErro 	+= "Centro Custo Credito Não Existe CC:" + Alltrim(oDados:itens[nI]:CentroCustoCredito) + CRLF
				lRet		:= .F.
			EndIf
		EndIf		

		//Validação Item Contabil de Debito
		If !Empty(oDados:itens[nI]:ItemContaDebito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cItemDebito := oDados:itens[nI]:ItemContaDebito
			cItemDebito := fTamSx3(cItemDebito,"CTD_ITEM")
			
			CTD->(dbSetOrder(1))//CTD_FILIAL+CTD_ITEM
			//If CTD->( dbSeek(xFilial('CTD') + oDados:itens[nI]:ItemContaDebito ))
			If CTD->( dbSeek(xFilial("CTD") + cItemDebito ))
				If CTD->CTD_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Item Contabil Debito Esta Bloqueado Item:" + Alltrim(oDados:itens[nI]:ItemContaDebito) + CRLF
					lRet		:= .F.
				EndIf
			Else
				cMsgErro 	+= "Item Contabil Debito Não Existe Item:" + Alltrim(oDados:itens[nI]:ItemContaDebito) + CRLF
				lRet		:= .F.
			EndIf
		EndIf

		//Validação Item Contabil de Credito
		If !Empty(oDados:itens[nI]:ItemContaCredito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cItemCredito := oDados:itens[nI]:ItemContaCredito
			cItemCredito := fTamSx3(cItemCredito,"CTD_ITEM")

			CTD->(dbSetOrder(1))//CTD_FILIAL+CTD_ITEM
			//If CTD->(dbSeek(xFilial('CTD') + oDados:itens[nI]:ItemContaCredito))
			If CTD->(dbSeek(xFilial("CTD") + cItemCredito))
				If CTD->CTD_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Item Contabil Credito Esta Bloqueado Item:" + Alltrim(oDados:itens[nI]:ItemContaCredito) + CRLF
					lRet		:= .F.
				EndIf
			Else
				cMsgErro 	+= "Item Contabil Credito Não Existe Item:" + Alltrim(oDados:itens[nI]:ItemContaCredito) + CRLF
				lRet		:= .F.
			EndIf
		EndIf		

		//Validação Item Contabil de Debito
		If !Empty(oDados:itens[nI]:ClasseValorDebito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cCLVLDebito := oDados:itens[nI]:ClasseValorDebito
			cCLVLDebito := fTamSx3(cCLVLDebito,"CTH_CLVL")
			
			CTH->(dbSetOrder(1))//CTH_FILIAL+CTH_CLVL
			//If CTH->(dbSeek(xFilial('CTH') + oDados:itens[nI]:ClasseValorDebito))
			If CTH->(dbSeek(xFilial("CTH") + cCLVLDebito))
				If CTH->CTH_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Classe Valor Debito Esta Bloqueado Item:" + Alltrim(oDados:itens[nI]:ClasseValorDebito) + CRLF
					lRet		:= .F.
				EndIf
			Else
				cMsgErro 	+= "Classe Valor Debito Não Existe Item:" + Alltrim(oDados:itens[nI]:ClasseValorDebito) + CRLF
				lRet		:= .F.
			EndIf
		EndIf

		//Validação Item Contabil de Credito
		If !Empty(oDados:itens[nI]:ClasseValorCredito)
			//Para o Texto ficar no tamanho certo do dicionario para evitar falha no Seek
			cCLVLCredito := oDados:itens[nI]:ClasseValorCredito
			cCLVLCredito := fTamSx3(cCLVLCredito,"CTH_CLVL")

			CTH->(dbSetOrder(1))//CTH_FILIAL+CTH_CLVL
			//If CTH->(dbSeek(xFilial('CTH') + oDados:itens[nI]:ClasseValorCredito))
			If CTH->(dbSeek(xFilial("CTH") + cCLVLCredito))
				If CTH->CTH_BLOQ == "1"//Bloqueado
					cMsgErro 	+= "Classe Valor Credito Esta Bloqueado Classe:" + Alltrim(oDados:itens[nI]:ClasseValorCredito) + CRLF
					lRet		:= .F.
				EndIf
			Else
				cMsgErro 	+= "Classe Valor Credito Não Existe Classe:" + Alltrim(oDados:itens[nI]:ClasseValorCredito) + CRLF
				lRet		:= .F.
			EndIf
		EndIf
		
		If Empty(oDados:itens[nI]:Historico)
			cMsgErro 	+= "Campo histórico obrigatório" + CRLF
			lRet		:= .F.
		EndIf
		
	Next nI
	
	//If nValDeb <> nValCre 
	If Abs(nValDeb - nValCre) >= 0.01
		cMsgErro 	+= "Lançamento com diferença de débito/crédito" + CRLF
		lRet		:= .F.
	EndIf
	
	If qtdReg > nNumLin
		cMsgErro 	+=  "Lançamento com mais de " + AllTrim(Str(nNumLin)) + " linhas" + CRLF
		lRet		:= .F.		
	Endif 
	EndIf
	
	If !lRet
		if lAviso
			AADD(aRet, "1"	 		)//Status
			AADD(aRet, cMsgAviso 	)//Msg
		else
			AADD(aRet, "3"	 		)//Status
			AADD(aRet, cMsgErro  	)//Msg
		EndIf	
		
	EndIf

	
	RestArea(aAreaCT1)
	RestArea(aArea)
	
return aRet

/*
===========================================================================================================================================
Função:              	xEncCod
Data.....:           	20/02/2019
Descricao / Objetivo:   Função que recebe Cnpj e Tipo (C=Cliente/F=Fornecedor), e descobre o código/loja correspondente (SA1/SA2) 
============================================================================================================================================
*/
  /*/{Protheus.doc} xEncCod
	Função que recebe Cnpj e Tipo (C=Cliente/F=Fornecedor), e descobre o código/loja correspondente (SA1/SA2) 
	@type  Static Function
	@author user
	@since 20/02/2019
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function xEncCod(cCgc,cTp)
	
	Local aArea 	:= GetArea()
	Local aAreaSA1	:= SA1->(GetArea())	
	Local aAreaSA2	:= SA2->(GetArea())
	Local cRet := ""
	
	If cTp == "C"
		dbSelectArea("SA1")
		SA1->(dbSetOrder(3))//A1_FILIAL+A1_CGC
		If SA1->(dbSeek(FwxFilial("SA1") + cCgc))
			cRet := SA1->A1_COD + SA1->A1_LOJA
		EndIf
	Else
		dbSelectArea("SA2")
		SA2->(dbSetOrder(3))//A2_FILIAL+A2_CGC
		If SA2->(dbSeek(FwxFilial("SA2") + cCgc))
			cRet := SA2->A2_COD + SA2->A2_LOJA	
		EndIf		
	EndIf
	
	RestArea(aAreaSA2)
	RestArea(aAreaSA1)	
	RestArea(aArea)
	
Return cRet

/*
=========================================================================================
Função:              	MyError
Data.....:           	20/02/2019
Descricao / Objetivo:   Função que retorna Error Log de rotina caso ocorra algum) 
==========================================================================================
*/
  /*/{Protheus.doc} MyError
	Função que retorna Error Log de rotina caso ocorra algum) 
	@type  Static Function
	@author user
	@since 20/02/2019
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function MyError(oError)
	
	Local nQtd := MLCount(oError:ERRORSTACK)
	Local ni
	Local cEr := ''
	 
	nQtd := IIF(nQtd > 4,4,nQtd) //Retorna as 4 linhas 
	
	For ni:=1 to nQTd
		cEr += MemoLine(oError:ERRORSTACK,,ni)
	Next ni

    //Define o nome do arquivo INC0166203
    cNomeArq := "\sap\errorcontabil" + Dtos(Date()) + " - " + StrTran(Time(),":","") + '.log"

    //Agora grava o conteúdo da variável em um arquivo
    MemoWrite(cNomeArq, oError:ERRORSTACK)

	Conout( oError:Description + "Deu Erro" )
	_aErr := {'ERROR',cEr}
	BREAK
	
Return .T.


/*
=========================================================================================
Função:              	fTamSx3
Data.....:           	09/10/2022
Descricao / Objetivo:   Função que retorna o Texto no tamanho do campo do Dicionario
						para auxiliar no Seek.
==========================================================================================
*/
  /*/{Protheus.doc} fTamSx3
	Função que retorna o Texto no tamanho do campo do Dicionario
						para auxiliar no Seek.
	@type  Static Function
	@author user
	@since 09/10/2022
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function fTamSx3(cTexto,cCampo)
Local cRet := ""
Local nTam := 10//TAMSX3(cCampo)[1]

Do CASE
	
	Case alltrim(cCampo) == "CT1_CONTA"
		nTam := Len(CT1->CT1_CONTA)
	
	Case alltrim(cCampo) == "CTT_CUSTO"
		nTam := Len(CTT->CTT_CUSTO)
	
	Case alltrim(cCampo) == "CTD_ITEM"
		nTam := Len(CTD->CTD_ITEM)
	
	Case alltrim(cCampo) == "CTH_CLVL"
		nTam := Len(CTH->CTH_CLVL)
	
	OtherWise
		nTam := Len(cTexto)

EndCase

cRet := Pad(cTexto,nTam)

Return cRet


//-----------------------------------------------------------------
//
//-----------------------------------------------------------------

  /*/{Protheus.doc} nGetCTFDoc(_dData,_cLote,_cSubLote)
	Rotina para pegar o ultimo numero do documento 
	@type  Static Function
	@author user
	@since 27/10/2025
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/

User Function GetCTFDoc(_dData,_cLote,_cSubLote)
Local cQuery := ""
Local cAlias := GetNextAlias()
Local cDoc   := "000000"

Default _dData    := Date()
Default _cLote    := "000001"
Default _cSubLote := Space(3)

cQuery := "SELECT NVL(MAX(CTF.CTF_DOC),'000000')AS CDOC from " + RetSqlName("CTF") + " CTF "
/*
cQuery += " INNER JOIN " + RetSqlName("CT2") + " CT2 "
cQuery += "     ON  CT2.CT2_DATA   = CTF.CTF_DATA "
cQuery += "     AND CT2.CT2_LOTE   = CTF.CTF_LOTE "
cQuery += "     AND CT2.CT2_SBLOTE = CTF.CTF_SBLOTE "
cQuery += "     AND CT2.CT2_FILIAL = '" + xFilial("CT2") + "' "
cQuery += "     AND CT2.D_E_L_E_T_ = ' ' "
*/
cQuery += " WHERE   CTF.CTF_DATA   = '" + DtoS(_dData) + "' "
cQuery += "     AND CTF.CTF_LOTE   = '" + _cLote       + "' "
cQuery += "     AND CTF.CTF_SBLOTE = '" + _cSubLote    + "' "
cQuery += "     AND CTF.CTF_USADO  = 'S' "
cQuery += "     AND CTF.CTF_FILIAL = '" + xFilial("CTF") + "' "
cQuery += "     AND CTF.D_E_L_E_T_ = ' ' "

dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAlias)

If (cAlias)->(!Eof())
	cDoc := Soma1((cAlias)->CDOC)
else
	cDoc := Soma1(cDoc)
EndIf

If Select(cAlias) > 0
	(cAlias)->(DbCloseArea())
EndIf

Return cDoc


  /*/{Protheus.doc} fIDSAP
	(long_description)
	@type  Static Function
	@author RABELO
	@since 21/11/2025
	@version version
	@param 	cIdSAP : Lote SAP
			cAnoSAP: Ano do Lote SAP
	@return Logico : Verdadeiro se achou
/*/

Static Function fIDSAP(cIdSAP,cAnoSAP)
Local cAliasQry := GetNextAlias()
Local lRet := .F.
Default cIdSAP  := Space(10)
Default cAnoSAP := SubStr(Dtos(Date()),1,4)

	BeginSql Alias cAliasQry
		SELECT COUNT(CT2.CT2_XSAP) CT2_XSAP
   			FROM  %Table:CT2% CT2
			WHERE   CT2.CT2_FILIAL = %xFilial:CT2%
				AND CT2.CT2_XSAP   = %Exp:cIdSAP%
				AND CT2.CT2_XANOSA = %Exp:cAnoSAP%
				AND CT2.%NotDel%
		GROUP BY CT2.CT2_XSAP
   	EndSql
	
	If (cAliasQry)->(!Eof())
		If (cAliasQry)->CT2_XSAP > 0
			lRet := .T.
		Else
			lRet := .F.
		EndIf
	Else
		lRet := .F.
	EndIf

Return lRet
