#Include "Totvs.CH"
#include "parmtype.ch"

/*/{Protheus.doc} CRMA980
Ponto de Entrada para Cadastro de cliente MVC
@author CAOA
@since 
@version V.03 
@project
@history    DAC Denilso - 24/02/2023 
            GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalizacao Limite de Credito)
            Revictalizacao processo limite de Credito, anteriormente iniciariam o processo com um campo Matriz, apos analise
            nao passou a utilizar este campo utilizando o campo XTPPED para o processo
@history    DAC Denilso - 06/04/2023	        
            GRUPO CAOA GAP FIN108 - Revitalizacao Credito [ Montadora ]
            Unificacao Pecas com Montadora
@Obs   
@tdn        https://tdn.totvs.com/pages/releaseview.action?pageId=616215550
/*/
User Function CRMA980()

	Local _aParam   := PARAMIXB
	Local _aArea    := FWGetArea()
	Local aAreaSA1	:= SA1->( FWGetArea() )
	Local _lRet     := .T.
	Local _oObj     := ""
	Local _cIdPonto := ""
	Local _cIdModel := ""
	Local _nOpcx
	//Local aRet		:= {}
	//Local cCodSA1	:= ""
	//Local cLojSA1	:= ""
	Local cAliasRD0	:= ""
	Local cMsgErr	:= ""		
	Local cMsgSol	:= ""
	Begin Sequence

		If _aParam == NIL
			FWRestArea(_aArea)
			FWRestArea(aAreaSA1)
			Return(_lRet)
		EndIf

		_oObj           := _aParam[1]
		_cIdPonto       := _aParam[2]
		_cIdModel       := _aParam[3]
		_nOpcx          := _oObj:GetOperation() // PEGA A OPERACAO

		//Na validacao total do formulario
		//If (_cIdPonto =="FORMPOS")
		//If (_cIdPonto =="MODELPRE")

		If (_cIdPonto =="MODELVLDACTIVE") //Na ativacao do modelo.

			_lRet := ZCRMA980LC(_nOpcx, .F.)  //Processo antes de Atualizar
			Break
		
		ElseIf (_cIdPonto =="MODELCOMMITNTTS") //apos a gravacao total do modelo e fora da transacao.

			If _nOpcx == 3 .or. _nOpcx == 4 //.or. _nOpcx == 5 //Inclusao ou Alteracao ou Excluir

				_lRet := ZCRMA980LC(_nOpcx)
					
				//If nOper == 5
	            //	xRet := u_M030DEL()
	           	//EndIf
					
				Break

			EndIf


			If _nOpcx == 5 //quando exclusao zero a loja para atualizar todos  DAC 03/04/2023	
				_cLoja := ""
			
			EndIf
			//Antes da gravação da tabela do formulário.

		ElseIf _cIdPonto == "FORMCOMMITTTSPRE" //Antes da gravacao da tabela do formulario.
	
			//Grava log RGLOG
			//Avalia antes de gravar se foi alterado algum campo customizado para gravar tabela de Log SZ2
				
			ZCRMA980VA(/*_cUserSol*/, /*_cRotina*/) //--- ALTERADO			
			//ElseIf  _cIdPonto == 'MODELPOS'
		ElseIf _cIdPonto == 'FORMPRE'
								
			If _cIdModel == "SA1MASTER" .And. _nOpcx == 3 // 3-INCLUSAO

				//PCCRFO - 01/09/2026 - Chamado 813
				If  _aParam[4] == "SETVALUE" .And. _aParam[5] == "A1_CGC" .And. !Empty(_aParam[6])
					If Empty(_oObj:GetValue("A1_COD"))
						_aRet:=GeraCodCli(_aParam[6])
						_oObj:SetValue("A1_COD"	,_aRet[1])
						_oObj:SetValue("A1_LOJA",_aRet[2])
					EndIf	
				EndIf	
					/*	lVldLoja	:= .t.								

						if M->A1_PESSOA =="J"
							aRet		:= u_F01DealD()
						Else
								
							cCodSA1		:= GetSXENum("SA1"	,"A1_COD"	,1)
							cLojSA1		:= "01"
							SA1->( dbSetOrder(1) )	//A1_FILIAL+A1_COD+A1_LOJA
							
							Do While SA1->( msSeek( FWxFilial("SA1")+cCodSA1+cLojSA1) )
									
								ConfirmSX8()
								cCodSA1	:=  GetSXENum("SA1"	,"A1_COD"	,1)										

							Enddo
							
							aAdd( aRet	,cCodSA1)
							aAdd( aRet	,cLojSA1)									
							
						Endif

						_aParam[6] := aRet[2]
						_oObj:LoadValue( "A1_COD"	,aRet[1]	)
						_oObj:LoadValue( "A1_LOJA"	,aRet[2]	)								

					endif

					EndIf

				EndIf */

			Endif

		ElseIf _cIdPonto == 'MODELPOS'
			
			if _nOpcx == 5 //Exclusão

				//ACSJ - 12/06/2026 - Verifica se existe vinculação com RD0
				cAliasRD0	:= GetNextAlias()

				BeginSQL Alias cAliasRD0

					SELECT	RD0_CODIGO	,RD0_NOME
					FROM 	%table:RD0% RD0
					WHERE 	%NotDel%
						AND RD0_FILIAL 	= %xFilial:RD0%
						AND RD0_XCLIEN 	= %Exp:SA1->A1_COD%
						AND RD0_XLOJA 	= %Exp:SA1->A1_LOJA%
				EndSQL

				If !(_lRet := (cAliasRD0)->(Eof()))



					cMsgErr	:= 	"Cliente não pode ser excluído" 													+ CRLF 	+ CRLF +;
								"Existe vinculação do Cliente com o cadastro de Participantes" 								+ CRLF +; 
								"Participante: " + (cAliasRD0)->RD0_CODIGO + "-" + Alltrim( (cAliasRD0)->RD0_NOME ) 

					cMsgSol := "Desvincule o Cliente/Loja do cadastro de Participantes antes de excluir o Cliente"

					Help(	NIL											,; 
							NIL											,;
							"ExistRD0"				                	,;
							NIL											,; 
							cMsgErr						            	,;
							1											,;	 
							0											,;
							NIL											,; 
							NIL											,; 
							NIL											,; 
							NIL											,; 
							NIL											,; 
							{cMsgSol}	     							 ;
						)					

				Endif

				(cAliasRD0)->( dbCloseArea() )

			Endif
	
		EndIf

	End Sequence
	
	FWRestArea(_aArea)
	FWRestArea(aAreaSA1)
	
Return(_lRet)

/*/{Protheus.doc} ZCRMA980LC
Processa Limite de Credito
@author     CAOA DAC - Denilso
@since      05/05/2023
@version    1.0
@project    FIN108- Revitalizacao L.C
@history    
@Obs   
@tdn        
/*/
Static Function ZCRMA980LC(_nOpcx, _lPrcLog)

Local _lRet      := .T.
Local _cCodCli
Local _cLoja
Local _cTpCred
Local _aRet //Retorno da funcao ZFATF014
Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))
Local _cFilAnapolis := AllTrim(SuperGetMV("CMP_FIL201 ",,"2010022001"))

Private nOpcx   := _nOpcx   //necessario pois a funcionalidade ZWSR005 espera como private  DAC 03/04/2023

Default _lPrcLog    := .T.

Begin Sequence

	_cCodCli	    := If(Type("M->A1_COD") 	== "C",M->A1_COD	    ,SA1->A1_COD)
	_cLoja		    := If(Type("M->A1_LOJA") 	== "C",M->A1_LOJA	    ,SA1->A1_LOJA)
	_cTpCred        := If(Type("M->A1_XTPCRED")	== "C",M->A1_XTPCRED	,SA1->A1_XTPCRED)

	If _lPrcLog	//Indica se processa Log's, caso nao somente processar o calculo do L.C. DAC 10/05/2023

       	//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
		If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //ANAPOLIS  GAP474      

			U_ZWSR006( _cCodCli , _cLoja ) // GAP331 - Retirar a integração (ZWSR006) dos pontos de entrada e deixar somente via Job

		EndIf
			
		//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" )
		If ( AllTrim(FWCodFil()) $ _cFilFRocha )  .Or. ( AllTrim(FWCodFil()) $ _cFilAnapolis ) //ANAPOLIS e FRANCO DA ROCHA GAP474      
		
			U_ZF10GENSAP("SA1", _cCodCli+_cLoja, "A1_XCDSAP", _nOpcx)    //LÃª tabela SZ7 para envio SAP
        
		EndIf
		
		//U_ZF10GENSAP("SA1", _cCodCli+_cLoja, "A1_XCDSAP", _nOpcx)    //LÃª tabela SZ7 para envio SAP
		
	Endif
		
	FwMsgRun(,{ || _aRet := U_ZFATF014(_cCodCli, _cTpCred, _cLoja, .T.) }, 'Limite Credito','Atualizando Limite de Credito Caoa, aguarde...')
	
End Sequence

If ValType(_aRet) <> "A" .or. _aRet == Nil

	_lRet := .F.

EndIF

Return(_lRet)

/*/{Protheus.doc} ZCRMA980LC
Grava LOG para Limite de Credito ZA2
@author     CAOA DAC - Denilso
@since      05/05/2023
@version    1.0
@project    FIN108- Revitalizacao L.C
@history    
@Obs   
@tdn        
/*/
Static Function ZCRMA980VA(_cUserSol, _cRotina)

Local _cAliasPesq  	:= GetNextAlias()
Local _lRet         := .T.
Local _cCampo
Local _cTitulo
Local _xValor
Local _xValorNovo

Default _cUserSol := RetCodUsr()
Default _cRotina  := "CAD. CLIENTES"

Begin Sequence

	BeginSql Alias _cAliasPesq

		SELECT  SX3.X3_CAMPO  AS CAMPO 
			   ,SX3.X3_TITULO AS TITULO 
		FROM %Table:SX3% SX3
		WHERE SX3.%NotDel%
			AND SX3.X3_ARQUIVO = 'SA1'
            AND (SX3.X3_PROPRI IN ('U') OR SUBSTR(SX3.X3_CAMPO,1,4) = 'A1_X')

	EndSql

    /*
			AND SX3.X3_FOLDER = (	SELECT SXA.XA_ORDEM 
								    FROM SXA010 SXA
								    WHERE
										SXA.%NotDel%
									    AND SXA.XA_ALIAS = %Exp:_cTable%
									    AND SXA.XA_PROPRI = 'U' 
                                        AND SXA.XA_DESCRIC LIKE 'Cr%')
    */

	If (_cAliasPesq)->(Eof())

		Break

	Endif

	(_cAliasPesq)->(DbGoTop())

	While (_cAliasPesq)->(!EOF())

		_xValor	:= SA1->(FieldGet(FieldPos((_cAliasPesq)->CAMPO)))

		If _xValor <> Nil

			_cCampo	    := AllTrim( (_cAliasPesq)->CAMPO )
			_xValorNovo := M->(&_cCampo)
			_cTitulo    := Upper(AllTrim( (_cAliasPesq)->TITULO ))
			If  _xValorNovo <> _xValor
				U_ZGENLZA2( _xValor, _xValorNovo, _cCampo, _cTitulo, "CAD. CLIENTES",/*_cUserSol*/)  //ZEMLOG.PRW
			Endif
		EndIf
		(_cAliasPesq)->(DbSkip())
	EndDo
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet
/*/{Protheus.doc} F01DealD
            Retorna a próxima loja disponível para o CNPJ
@type       Static Function
@author     TOTVS
@since      26/09/2025
@version    12.1.2410
@param      cCNPJ   ,character  ,CNPJ
@return             ,array      ,[1]-Código
                                 [2]-Loja
@history 29/10/2026;Wanderley M Silva;Chamado 000920 - iinclusao dos grupos de clientes ZCRi e ZCRC
/*/         
User Function F01DealD()
	Local aArea			as array
	Local aAreaSA1		as array
    Local cRaizCNPJ    	as character
    Local cLoja        	as character    
    Local cProxLoja    	as character
    Local cAliasQry    	as character
	Local cCodSA1		as character
	Local cTipo			as character
	Local lJaExiste		as logical
	Local nMaior       	as numeric

	cRaizCNPJ     		:= ""
	cLoja         		:= ""
	nMaior        		:= 0
	cProxLoja     		:= ""
	cAliasQry     		:= ""
	aArea				:= FWGetArea()
	aAreaSA1			:= SA1->( FWGetArea() )
	lJaExiste			:= .F.
	cCodSA1				:= ""
	cTipo				:= ""

	cTipo				:= ZZV->ZZV_GRCTCL	
	cCNPJ				:= AllTrim( ZZV->ZZV_CNPJ )

	// Chamado 000920
	if Alltrim( cTipo ) $ "ZCPJ|ZCRC|ZCRI" // SO ENTRA SE Alltrim( ZZV->ZZV_GRCTCL ) $ "ZCPJ|ZCRC|ZCRI" MANTIDO PARA COMO GARANTIA

		cRaizCNPJ	:= Substr( cCNPJ ,1	,8  )   // Raiz = 8 primeiros dígito

		cAliasQry   	:= GetNextAlias()

		BeginSQL Alias cAliasQry

			SELECT MAX(A1_LOJA) AS MAIOR_LOJA	,A1_COD			
			FROM    %table:SA1% SA1             
			WHERE   SA1.A1_FILIAL                       =  %xFilial:SA1%
				AND SUBSTRING( SA1.A1_CGC    ,1  ,8 )   =  %exp:cRaizCNPJ%               
				AND SA1.D_E_L_E_T_                      =  ' '   
			GROUP BY A1_COD            

    	EndSQL

		SA1->( dbSetOrder(1) )	//A1_FILIAL+A1_COD+A1_LOJA

		if (cAliasQry)->( EoF() )		

			cCodSA1		:= GetSXENum("SA1"	,"A1_COD"	,1)
			cProxLoja	:= "01"
			
			Do While SA1->( msSeek( FWxFilial("SA1")+cCodSA1+cProxLoja) )
					
				ConfirmSX8()
				cCodSA1	:=  GetSXENum("SA1"	,"A1_COD"	,1)										

			Enddo

		Else

			cCodSA1		:= (cAliasQry)->A1_COD
			cProxLoja	:= Soma1( (cAliasQry)->MAIOR_LOJA )
			
			Do While SA1->( msSeek( FWxFilial("SA1")+cCodSA1+cProxLoja) )
								
				cProxLoja	:= Soma1( cProxLoja  )	

			Enddo

		Endif

		(cAliasQry)->( dbCloseArea() )
	Endif

	FWRestArea( aArea		)
	FWRestArea( aAreaSA1	)
   
Return( {cCodSA1,cProxLoja} )

/*/{Protheus.doc} GeraCodCli
Gera automaticamente Codigo / Loja para o Cliente
@type       Static Function
@author		Plinio Ribeiro
@since      01/09/2026
@param      Character	,CPF/CNPJ do Cliente
@return		Array		,{Codigo,Loja}
/*/         
Static Function GeraCodCli(cCNPJ)

	Local aArea		As Array
	Local cCodCli	As Character
    Local cCodLoj   As Character
	Local cTipo		As Character

	aArea	:= SA1->(FWGetArea())

	cCodCli	:= ""
	cCodLoj := ""

	If IsInCallStack("U_FSJBPRC1")	//Integração Dealernet
		cTipo	:= AllTrim(ZZV->ZZV_GRCTCL)
		cCNPJ	:= AllTrim(ZZV->ZZV_CNPJ)
		cCpf    := Alltrim(ZZV->ZZV_CPF)
	Else
		cTipo	:= "ZCPJ"
	EndIf

	If Alltrim( cTipo ) $ "ZCPJ|ZCRI|ZCRC" //Cliente nacional PJ

		cCodLoj := "00"

		If Len(AllTrim(cCNPJ)) = 14

			SA1->(DbSetOrder(3)) //A1_FILIAL+A1_CGC
			If SA1->(DbSeek(xFilial("SA1")+Left(cCNPJ,8)))

				cCodCli := SA1->A1_COD

				SA1->(DbSetOrder(1)) //A1_FILIAL+A1_COD+A1_LOJA
				SA1->(DbSeek(xFilial("SA1")+cCodCli))

				While SA1->(!Eof()) .And. SA1->(A1_FILIAL+A1_COD) == xFilial("SA1")+cCodCli
					cCodLoj  := SA1->A1_LOJA
					SA1->(DbSkip())
				End

			EndIf

		EndIf

		cCodLoj := Soma1(cCodLoj)

		If Empty(cCodCli)
			cCodCli := U_F0113410("SA1")
		EndIf

	EndIf

	If cTipo == "ZCPF" //Cliente nacional PF

		If Len(AllTrim(cCpf)) = 11

			SA1->(DbSetOrder(3))
			If SA1->(DbSeek(xFilial("SA1")+cCpf)) 

				//Se ja existe retorno o codigo+loja e o proprio execauto tratará a duplicidade
				cCodCli := SA1->A1_COD
				cCodLoj := SA1->A1_LOJA				

			Else

				cCodCli := U_F0113410("SA1") //PCCRFO - 26/10/2026 - Chamado 000910
				cCodLoj	:= "01"

			Endif

		Endif

	Endif

	If cTipo == "ZCEX" //Cliente estrangeiro
			
		cCodCli := U_F0113410("SA1") //PCCRFO - 26/10/2026 - Chamado 000910
		cCodLoj	:= "01"

	Endif

	FWRestArea(aArea)
   
Return({cCodCli,cCodLoj})
