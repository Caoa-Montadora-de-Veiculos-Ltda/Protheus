/*/{Protheus.doc} ZFISF012
Liberar os campos para alteração
@param  	
@author 	A. Junior
@version  	P12.1.25
@since  	13/05/2025
@return  	NIL
@obs
@project
@history
/*/

#Define CRLF Chr(13) + Chr(10)
User Function MT110VLD()
Local _cMod   := cModulo
Local _lRet   := .T.
Local cQuery    	:= ""
Local cAliasTMP	 := GetNextAlias()

if _cMod == "FIS"

        if Paramixb[1] == 4

            cCodPro:= C1_PRODUTO   //Habilita o campo p/ edição
            cQuery += "SELECT B1_TIPO FROM " + RetSQLName( 'SB1' ) + CRLF
            cQuery += "WHERE B1_COD  = '" + cCodPro +"'" + CRLF
            cQuery := ChangeQuery(cQuery)

            DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasTMP, .T., .T. )
            nTipo := (cAliasTMP)->B1_TIPO
            if nTipo == 'MM'
                MsgStop( "<b>TOTVS</b><br><br><b>REQUISIÇÃO CONTÉM PRODUTO DE MANUTENÇÃO</b><br><br> Produtos de manutenção não podem ser alterados. <br> Exclua a requisição ou crie um nova. ", 'TOTVS')
                _lRet  := .F.
            else 
                _lRet  := .T.
            endif

        endif

else

    //M->B1_DESC<>1     //Desabilita o campo p/ edição
    _lRet   := .T.
    Return(_lRet)
  
Endif

Return(_lRet)
