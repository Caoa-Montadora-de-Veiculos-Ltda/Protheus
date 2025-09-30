#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFATF010.PRW
Função de Consulta do Faturamento - CAOA
@author DAC - Denilso
@since 05/09/2025
@version 1.0
@type function
/*/

Function U_ZFATR031(_lJob)
Local _lRet := .F.														As Logical
Local _aArea 		:= GetArea()										As Array	
Local _cCodSolDe   	:= Space(Len(ZZR->ZZR_USUSOL))						As Character
Local _cCodSolAte   := Space(Len(ZZR->ZZR_USUSOL))						As Character
Local _cCadastro    := OemToAnsi("Pendencias de Retorno Remessa")   	As Character
Local _cTitle  	    := OemToAnsi("Pendencias de Retorno Remessa")   	As Character
Local _aSays	    := {}												As Array
Local _aButtons	    := {}												As Array
Local _aPar    	    := {}												As Array
Local _aRet    	    := {}												As Array
Local _nRet			:= 0												As Numeric
Local _oSay																As Object

Default _lJob 		:= If( IsBlind(),.T.,.F.)						

Begin Sequence 

	If _lJob
		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ031] Iniciado processamento Verificando Remessas a vencer e ou vencidas ")
		ZFTR31PRC1(_lJob)
		Break
	Endif 
   	aAdd(_aPar,{1,OemToAnsi("Cod Solicitante de     : ") ,_cCodSolDe			,"@!"		,".T."	,"USR" 	,".T."	,100,.F.}) 
   	aAdd(_aPar,{1,OemToAnsi("Cod Solicitante ate    : ") ,_cCodSolAte		    ,"@!"		,".T."	,"USR"	,".T."	,100,.T.}) 
	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem  como objetivo gerar planilha com dados referente a.")) 
	aAdd(_aSays,OemToAnsi("Remessa de Veículo, tendo informações de a vencer o retorno  e  ou  ja")) 
	aAdd(_aSays,OemToAnsi("Vencido de acordo com os parâmetros de retorno Cliente Remessa ")) 
	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"ZFATR031",.T.,.T.) 	}})

	FormBatch( _cCadastro, _aSays, _aButtons )
	If _nRet <> 1
		Break
	Endif
	If Len(_aRet) == 0
    	Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
    	Break 
    Endif
	FWMsgRun(,{|| ZFTR31PRC1( _lJob, _aRet, @_oSay) },,"Verificando Remessas a vencer e ou vencidas, aguarde...")

End Sequence
RestArea(_aArea)
Return _lRet 



/*/{Protheus.doc} ZFTR31PRC1
Função para consulta do Faturamento e envia por email, destinatários no parametro: CMV_FAT002 E CMV_FAT003.
@author Sandro Ferreira 
@since 13/04/2021
@version 1.0
@type function
/*/
Static Function ZFTR31PRC1(_lJob, _aRet, _oSay)
Local _cAliasPesq  	:= GetNextAlias()																	As Character
Local _dDataRef 	:= DtoS(Date()) 						 											As Character	//data para contagem dias
Local _cCab			:= "Retorno de Remessa a Vencer ou em Atraso"										As Character
Local _cCabRow		:= "Retorno Remessa"																As Character
Local _cPasta    	:= SuperGetMV( "CAOA_NFR16" ,,"\temp\")  											As Character 	//Local de armazenamento do arquivo
Local _cArquivo	 	:= ""																				As Character
Local _cEmaicc    	:= SuperGetMV( "CAOA_NFR17" ,,"") 													As Character	//Destinatarios do email
Local _cEmails     	:= "" 																				As Character
Local _cAssunto     := "Posicao Pendencias de Retorno Remessa, referente ao dia:   " +  dtoc(date())	As Character
Local _cRotina     	:= "ZFATR031" 																		As Character
Local _cHtml      	:= ""																				As Character
Local _cObsMail	 	:= ""																				As Character
Local _cReplyTo   	:= ""																				As Character	
Local _cUsuSolDe	:= ""																				As Character
Local _cUsuSolAte	:= ""																				As Character
Local _cWhere 		:= ""																				As Character
Local _cUserSol																							As Character
Local _cMsg																								As Character

Local _aCab			:= {}																				As Array
Local _aAnexos    	:= {}																				As Array
Local _aEnvio		:= {}																				As Array	

Local _nDiasRef 	:= SuperGetMV( "CAOA_NFR18" ,,10) 													As Numeric 	//quantidade de dias para envio e-mail 			
Local _nPos																								As Numeric

Local _lMsgErro 	:= .T.																				As Logical
Local _lMsgOK 	 	:= .F.																				As Logical
Local _lGerado																							As Logical

Local _oFWMsExcel																						As Object

Default _lJob       := If( IsBlind(),.T.,.F.)
Default _aRet 		:= {}

Begin Sequence
	//Atualizar data para procura
	_dDataRef 	:= DtoS(Date()+_nDiasRef) 
	//Verificar se foi informado parametros
	If Len(_aRet) > 0 .And. !Empty(_aRet[2])
		_cUsuSolDe 	:= _aRet[1] 
		_cUsuSolAte := _aRet[2]
		_cWhere := "AND ZZR.ZZR_USUSOL BETWEEN '" + _cUsuSolDe+ "' AND '" + _cUsuSolAte + "' "
	Endif 
	_cWhere := "%"+_cWhere+"%"

	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
	    SELECT  ZZR.ZZR_USUSOL

				,COALESCE( ZZR.R_E_C_N_O_, 0)  AS  NREGZZR
				,COALESCE( SB1.R_E_C_N_O_, 0)  AS  NREGSB1
				,COALESCE( SA1.R_E_C_N_O_, 0)  AS  NREGSA1
				,CASE
	        		WHEN ZZR_DTRCLI  < 		%Exp:DtoS(Date())%		THEN 'VENCIDO'
	        		WHEN ZZR_DTRCLI  >= 	%Exp:DtoS(Date())%  	THEN 'A VENCER'
            		ELSE 'NAO ENCONTRADO'
        			END AS STATUS
				,COALESCE(UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(ZZR.ZZR_OBS , 2000, 1)),' ') AS ZZR_OBS
	    FROM %Table:ZZR% ZZR
        JOIN %Table:SB1% SB1
			ON  SB1.%NotDel% 
            AND SB1.B1_FILIAL 	= %xFilial:SB1%
            AND SB1.B1_COD		= ZZR.ZZR_PRODUT
		LEFT JOIN %Table:SA1% SA1
			ON  SA1.%NotDel% 
			AND SA1.A1_FILIAL 	= %xFilial:SA1%
			AND SA1.A1_COD		= ZZR.ZZR_CODCLI
			AND SA1.A1_LOJA 	= ZZR.ZZR_LOJCLI
	   	WHERE ZZR.%NotDel% 
	        AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_DTRCLI  <=  %Exp:_dDataRef%
	        AND ZZR.ZZR_STATUS 	= '4' 
			%Exp:_cWhere%

		ORDER BY ZZR.ZZR_USUSOL, ZZR.ZZR_DTRCLI
	EndSql 
	If (_cAliasPesq)->(Eof()) 
		_cMsg := "Nao existe dadoa para gerar Relatorio de Retorno Remessa para Usuario de "+_cUsuSolDe+ " Ate "+_cUsuSolAte
		U_ZGenConOut( _cMsg, "ZFATR031")
		If !_lJob
			FWAlertWarning(_cMsg,"ATENCAO")
		Endif 
		Break
	Endif 
    //Criar Colunas da Planilha
	aAdd(	_aCab, {"Cod Cliente"		,1	,1}	)
	aAdd(	_aCab, {"Loja Cliente"		,1	,1}	)
	aAdd(	_aCab, {"Nome Cliente"		,1	,1}	)
	aAdd(	_aCab, {"Cod Produto"		,1	,1}	)
	aAdd(	_aCab, {"Descricao"			,1	,1}	)
	aAdd(	_aCab, {"Chassi"			,1	,1}	)
	aAdd(	_aCab, {"Valor"				,3	,2}	)
	aAdd(	_aCab, {"Solicitante"		,1	,1}	)
	aAdd(	_aCab, {"Resp Inclusao"		,1	,1}	)
	aAdd(	_aCab, {"Data Inclusao"		,2	,4}	)
	aAdd(	_aCab, {"N.Fiscal Remessa"	,1	,1}	)
	aAdd(	_aCab, {"Serie NF"			,1	,1}	)
	aAdd(	_aCab, {"Data NF"			,2	,4}	)
	aAdd(	_aCab, {"Data Ret Cliente"	,2	,4}	)
	aAdd(	_aCab, {"Data Ret Fiscal"	,2	,4}	)
	aAdd(	_aCab, {"Status"			,1	,1}	)
	aAdd(	_aCab, {"Dias"				,3	,1}	)

	_aEnvio 	:= {}
	(_cAliasPesq)->(DbGotop())
	While (_cAliasPesq)->(!Eof()) 
		_cUserSol := (_cAliasPesq)->ZZR_USUSOL
        //Criando o objeto que irá gerar o conteúdo do Excel
	    _oFWMsExcel := FWMSExcel():New()
	    //Criando a Aba - Posição de Faturamento
	    _oFWMsExcel:AddworkSheet(_cCab)
 	    //Criando a Tabela
	    _oFWMsExcel:AddTable(_cCab,	_cCabRow)
        For _nPos := 1 To Len(_aCab)
            _oFWMsExcel:AddColumn(_cCab, _cCabRow, _aCab[_nPos,1], _aCab[_nPos,2], _aCab[_nPos,3])
        Next
		_cArquivo	:= _cPasta + "psremessa"+AllTrim((_cAliasPesq)->ZZR_USUSOL)+DtoS(Date())+(SubsTr(Time(),1,2)+SubsTr(Time(),4,2))+".xml"
		_aAnexos	:= {}
		_lGerado 	:= .F. 
		While (_cAliasPesq)->(!Eof()) .And. _cUserSol == (_cAliasPesq)->ZZR_USUSOL
			//Posiciona Registros
			ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
			SB1->(DbGoto((_cAliasPesq)->NREGSB1))
			SA1->(DbGoto((_cAliasPesq)->NREGSA1))
			_oFWMsExcel:AddRow(_cCab,_cCabRow,{;
							ZZR->ZZR_CODCLI ,;
							ZZR->ZZR_LOJCLI ,;
							SA1->A1_NOME ,;
							ZZR->ZZR_PRODUT ,;
							SB1->B1_DESC ,;
							ZZR->ZZR_CHASSI ,;
							ZZR->ZZR_VALOR ,;								
							FWSFALLUSERS({ZZR->ZZR_USUSOL})[1,4] ,;
							FWSFALLUSERS({ZZR->ZZR_USUINC})[1,4] ,;
							ZZR->ZZR_DTINC ,; 
							ZZR->ZZR_NFSREM ,;
							ZZR->ZZR_NFSSER ,;
							ZZR->ZZR_NFSEMI ,; 
							ZZR->ZZR_DTRCLI ,;
							ZZR->ZZR_DTRFIS ,;
							(_cAliasPesq)->STATUS ,; 
							ZZR->ZZR_DTRCLI - Date() ;
							})    
			_lGerado	:= .T.							
			(_cAliasPesq)->(DbSkip())
		EndDo 
		//não selecionou nenhum registro 
		If !_lGerado
			Loop
		Endif 

        //Ativando o arquivo e gerando o xml
	    _oFWMsExcel:Activate()
	    _oFWMsExcel:GetXMLFile(_cArquivo)

		_cEmails    := AllTrim(UsrRetMail(_cUserSol))
		If !Empty(_cEmails)
	   		_cObsMail 	:= "ENVIO DA POSICAO DE RETORNO REMESSA:   " + DtoC(date())
			_cHtml		:= ""
       		//-- REGISTRO DE HISTORICO (TABELA SZU)
			_cHtml 		+= '<br>'
			_cHtml 		+= 'Em anexo a posição de Remessas a Vencer e ou Vencidas referente ao dia: ' + DtoC(date())
			_cHtml 		+= '</br>'
			_cHtml 		+= '<br>'
			_cHtml 		+= '</br>'

			_cHtml 		+= '<table border="0" width="100%">'
			_cHtml 		+= '	<tbody>'
			_cHtml 		+= '      	<tr>'
			_cHtml 		+= '      <td class="Mini"></td>'
			_cHtml 		+= '    	</tr>'
			_cHtml 		+= '      <tr>'
			_cHtml 		+= '      <td class="Mini" align="left" valign="baseline">'
			_cHtml 		+= '      <p><strong>by CAOA - Pendencias de Remessa '+If(_lJob,'ZFATJ031','ZFATR031')+' </strong></p>'
			_cHtml 		+= '      </td>'
			_cHtml 		+= '    	</tr>'
			_cHtml 		+= '  	</tbody>'
			_cHtml 		+= '</table >
			_cHtml 		+= '<br>'
			_cHtml 		+= '</br>'
       	       	
       		//-- Inclui Planilha gerada como anexo
	   		Aadd(_aAnexos, _cArquivo)
       		U_ZGENMAIL(	_cEmails, _cEmaicc, _cAssunto, _cHtml, _aAnexos, _lMsgErro, _lMsgOK, _cRotina, _cObsMail, _cReplyTo )                
			Aadd(_aEnvio, _cEmails)	
		Else 
			_cMsg := "Nao existe Email informado para o Solicitante codigo "+_cEmails+" o arquivo foi gerado em "+_cArquivo
			U_ZGenConOut( _cMsg, "ZFATR031")
			If !_lJob
				FWAlertWarning(_cMsg,"ATENCAO")
			Endif 
		Endif
		//FINALIZO O OBJETO
		_oFWMsExcel:DeActivate()
		FreeObj(_oFWMsExcel)
	EndDo 	
	If Len(_aEnvio) > 0
		_cMsg := "Email's enviados para conferencia : "+ CRLF + CRLF
		For _nPos := 1 To Len(_aEnvio)
			_cMsg += _aEnvio[_nPos] + CRLF
		Next 
	Else 
		_cMsg := "N�o existem pendencias para envio de email para conferencia : "+ CRLF
	Endif 
	U_ZGenConOut( _cMsg, "ZFATR031")
	If !_lJob
		FWAlertWarning(_cMsg,"ATENCAO")
	Endif 
End Sequence		
If Select((_cAliasPesq)) <> 0
    (_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return Nil
